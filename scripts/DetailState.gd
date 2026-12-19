extends RefCounted

const DetailContent := preload("res://scripts/DetailContent.gd")

const DETAIL_DATA_VER := 1
const VOICE_CACHE_LIMIT := 16
const AFFECTION_BAK := "user://affection.cfg.bak"
const AFFECTION_TMP := "user://affection.cfg.tmp"
const AFFECTION_OLD := "user://affection.cfg.old"
const PRE_IMPORT_BAK := "user://affection_pre_import.bak"

const TYPING_SPEED_CPS := {
	"slow": 18.0,
	"normal": 30.0,
	"fast": 60.0,
	"instant": 99999.0,
}

var host: Node = null

## 持久化数据（真实进度）
var meta: Dictionary = {
	"ver": DETAIL_DATA_VER,
	"last_settle_date": "",
}
var prefs: Dictionary = {}
var roles: Dictionary = {}

## 满级彩蛋「体验模式」临时影子状态（退出体验即丢弃，绝不写盘、不污染真实进度）
var trial_roles: Dictionary = {}

## 本次运行级状态（不落盘）
var settled_op_ids: Array = []
var voice_catalog_cache: Dictionary = {}
var voice_lru_order: Array = []
var date_override := ""
var force_save_fail := false
var cli_mute_session := false
var cli_voiceoff_session := false


func _init(p_host: Node) -> void:
	host = p_host
	prefs = default_prefs()


static func default_prefs() -> Dictionary:
	return {
		"vol_bgm": 1.0,
		"vol_sfx": 1.0,
		"vol_voice": 1.0,
		"mute_bgm": false,
		"mute_sfx": false,
		"mute_voice": false,
		"typing_speed": "normal",
		"reduce_motion": false,
		"pat_direct": false,
		"scenic_auto": false,
	}


static func default_role_state() -> Dictionary:
	return {
		"daily_date": "",
		"daily_done": {},          # {"chat": true, "present": true, "pat": true, "view": true}
		"claimed_rewards": {},     # {"lv2_daily": true, ...}
		"outfit": "default",       # "default" | "daily" | "formal"
		"frame_enabled": false,    # Lv.6 相框开关
		"greet_enabled": true,     # Lv.9 专属主页问候开关
		"voice_favs": {},          # {"kimi/ch1/1": true, ...}
		"chapter_warned": {},      # {"ch1": true, ...}
		"last_topic": "",
		"recent_topics": [],       # 最近话题 ID，保证前两次不重复
		"last_choice": "",         # 最近一次聊天选项 ID（如 "ticket" / "page"）
		"choice_history": {},      # 曾经选过的选项 ID 集合（如 {"ticket": true}）
		"pending_chat_revisit": "",    # 待触发聊天回访台词
		"pending_scenic_revisit": "",  # 待触发风景回访台词（次日优先）
		"pending_scenic_date": "",     # 触发风景当天的日期
		"scenic_endings": {},          # {"last_train": "2026-12-17", ...}
		"pat_idx": 0,
	}


func is_experience_mode() -> bool:
	return host != null and bool(host.aff_boost_mode)


func current_date() -> String:
	if date_override != "":
		return date_override
	return String(host.today_str())


## 防时钟回拨：仅当日期严格前进时更新 last_settle_date 并刷新每日首奖
func effective_date() -> String:
	var today := current_date()
	var last := String(meta.get("last_settle_date", ""))
	if last == "":
		return today
	if today < last:
		# 时钟回拨：沿用已记录的较晚日期，防止重复刷每日首奖
		return last
	return today


func _advance_settle_date_if_needed() -> String:
	var eff := effective_date()
	var last := String(meta.get("last_settle_date", ""))
	if last == "" or eff > last:
		meta["last_settle_date"] = eff
	return eff


func _ensure_role_dict(bucket: Dictionary, role_id: String) -> Dictionary:
	if not bucket.has(role_id) or typeof(bucket[role_id]) != TYPE_DICTIONARY:
		bucket[role_id] = default_role_state()
	var rs: Dictionary = bucket[role_id]
	var def := default_role_state()
	for k in def.keys():
		if not rs.has(k):
			rs[k] = def[k].duplicate(true) if (typeof(def[k]) == TYPE_DICTIONARY or typeof(def[k]) == TYPE_ARRAY) else def[k]
	return rs


func get_real_role_state(role_id: String) -> Dictionary:
	return _ensure_role_dict(roles, role_id)


func get_active_role_state(role_id: String) -> Dictionary:
	if is_experience_mode():
		if not trial_roles.has(role_id):
			trial_roles[role_id] = get_real_role_state(role_id).duplicate(true)
		return _ensure_role_dict(trial_roles, role_id)
	return get_real_role_state(role_id)


func clear_trial_state() -> void:
	trial_roles.clear()


func has_daily_done(role_id: String, action_id: String) -> bool:
	var rs := get_active_role_state(role_id)
	var eff := effective_date()
	if String(rs.get("daily_date", "")) != eff:
		return false
	return bool((rs.get("daily_done", {}) as Dictionary).get(action_id, false))


func _mark_daily_done(rs: Dictionary, eff: String, action_id: String) -> void:
	if String(rs.get("daily_date", "")) != eff:
		rs["daily_date"] = eff
		rs["daily_done"] = {}
	(rs["daily_done"] as Dictionary)[action_id] = true


func is_reward_claimed(role_id: String, reward_id: String) -> bool:
	var rs := get_active_role_state(role_id)
	return bool((rs.get("claimed_rewards", {}) as Dictionary).get(reward_id, false))


func is_reward_eligible(role_id: String, reward_id: String) -> bool:
	var tier := DetailContent.get_reward_tier(reward_id)
	if tier.is_empty():
		return false
	var lv := int(host.affection_lv(role_id))
	var pts := int(host.affection_pts(role_id))
	return lv >= int(tier["req_lv"]) and pts >= int(tier["req_pts"])


func reward_missing_pts(role_id: String, reward_id: String) -> int:
	var tier := DetailContent.get_reward_tier(reward_id)
	if tier.is_empty():
		return 0
	return maxi(0, int(tier["req_pts"]) - int(host.affection_pts(role_id)))


func has_unclaimed_rewards(role_id: String) -> bool:
	if is_experience_mode():
		return false
	for tier in DetailContent.REWARD_TIERS:
		var rid := String(tier["id"])
		if is_reward_eligible(role_id, rid) and not is_reward_claimed(role_id, rid):
			return true
	return false


func is_outfit_unlocked(role_id: String, outfit_id: String) -> bool:
	if is_experience_mode():
		return true
	var o := DetailContent.get_outfit(role_id, outfit_id)
	if o.is_empty():
		return false
	var req := String(o.get("unlock_reward", ""))
	if req == "":
		return true
	return is_reward_claimed(role_id, req)


func is_frame_unlocked(role_id: String) -> bool:
	if is_experience_mode():
		return true
	return is_reward_claimed(role_id, "lv6_frame")


func is_note_unlocked(role_id: String) -> bool:
	if is_experience_mode():
		return true
	return is_reward_claimed(role_id, "lv9_note")


func get_equipped_outfit(role_id: String) -> String:
	var rs := get_active_role_state(role_id)
	var oid := String(rs.get("outfit", "default"))
	if not is_outfit_unlocked(role_id, oid):
		return "default"
	return oid


## ---- 统一事务备份与原子落盘 ----
func _snapshot_all() -> Dictionary:
	return {
		"affection": host.affection.duplicate(true),
		"meta": meta.duplicate(true),
		"prefs": prefs.duplicate(true),
		"roles": roles.duplicate(true),
	}


func _restore_snapshot(snap: Dictionary) -> void:
	host.affection = snap["affection"].duplicate(true)
	meta = snap["meta"].duplicate(true)
	prefs = snap["prefs"].duplicate(true)
	roles = snap["roles"].duplicate(true)


func _is_op_settled(op_id: String) -> bool:
	return op_id != "" and settled_op_ids.has(op_id)


func _record_op_settled(op_id: String) -> void:
	if op_id == "":
		return
	settled_op_ids.append(op_id)
	if settled_op_ids.size() > 64:
		settled_op_ids.pop_front()


func commit_atomic() -> bool:
	if force_save_fail:
		return false
	return bool(host.save_affection_atomic())


## 共用扣币与加好感入口（旧资料页「送心意」与详情页「赠送礼物」共享同一扣款过程）
func settle_heart_token(role_id: String, from_detail: bool, op_id: String = "", gift_id: String = "") -> Dictionary:
	if not host.PLANTS.has(role_id):
		return {"ok": false, "err": "invalid_role"}
	if _is_op_settled(op_id):
		return {"ok": false, "err": "duplicate_op"}
	if is_experience_mode():
		if from_detail:
			return {
				"ok": true,
				"experience": true,
				"aff_delta": 0,
				"token_delta": 0,
				"gift_id": gift_id,
				"msg": "体验中，不消耗、不保存进度",
			}
		# 旧送心意在体验模式下也不消耗真实代币
		return {"ok": false, "err": "experience_mode", "msg": "体验中，不消耗、不保存进度"}
	if int(host.affection["tokens"]) <= 0:
		return {"ok": false, "err": "no_tokens", "msg": "通关可获得心意代币"}

	var snap := _snapshot_all()
	var eff := _advance_settle_date_if_needed()
	var rs := get_real_role_state(role_id)
	var base_gain := 25.0
	var extra_gain := 0.0
	var first_detail_gift := false
	if from_detail and not has_daily_done(role_id, "present"):
		extra_gain = 15.0
		first_detail_gift = true
		_mark_daily_done(rs, eff, "present")

	host.affection["tokens"] = maxi(0, int(host.affection["tokens"]) - 1)
	var before_badges := int(host.affection_badges(role_id))
	var total_gain := base_gain + extra_gain
	host._affection_add_pts_core(role_id, total_gain, not from_detail)
	var after_badges := int(host.affection_badges(role_id))
	if after_badges > before_badges:
		host.aff_up = {
			"key": role_id,
			"level": host.AFFECTION_MAX_LV,
			"text": "徽章升阶！" + String(host.AFF_BADGE_NAMES[after_badges - 1]),
			"badge": after_badges,
			"t": 3.6,
			"max": 3.6,
		}

	if not commit_atomic():
		_restore_snapshot(snap)
		return {"ok": false, "err": "save_failed", "msg": "保存失败，已回滚，请重试"}

	_record_op_settled(op_id)
	return {
		"ok": true,
		"experience": false,
		"aff_delta": int(total_gain),
		"base_gain": int(base_gain),
		"extra_gain": int(extra_gain),
		"first_bonus": first_detail_gift,
		"token_delta": -1,
		"tokens_left": int(host.affection["tokens"]),
		"gift_id": gift_id,
	}


## 统一详情互动结算入口（chat / pat / view；present 走 settle_heart_token）
func settle_interaction(role_id: String, action_id: String, op_id: String, payload: Dictionary = {}) -> Dictionary:
	if not DetailContent.has_role(role_id):
		return {"ok": false, "err": "unsupported_role"}
	if _is_op_settled(op_id):
		return {"ok": false, "err": "duplicate_op"}
	if action_id == "present":
		return settle_heart_token(role_id, true, op_id, String(payload.get("gift_id", "")))

	var base_first_map := {"chat": 20, "pat": 30, "view": 50}
	if not base_first_map.has(action_id):
		return {"ok": false, "err": "invalid_action"}

	if is_experience_mode():
		var trs := get_active_role_state(role_id)
		var eff_t := effective_date()
		_apply_interaction_memory(trs, role_id, action_id, eff_t, payload)
		_record_op_settled(op_id)
		return {
			"ok": true,
			"experience": true,
			"aff_delta": 0,
			"first_bonus": false,
			"msg": "体验中，不消耗、不保存进度",
		}

	var snap := _snapshot_all()
	var eff := _advance_settle_date_if_needed()
	var rs := get_real_role_state(role_id)
	var first_bonus := not has_daily_done(role_id, action_id)
	var aff_delta := int(base_first_map[action_id]) if first_bonus else 0
	if first_bonus:
		_mark_daily_done(rs, eff, action_id)
	_apply_interaction_memory(rs, role_id, action_id, eff, payload)
	if aff_delta > 0:
		host._affection_add_pts_core(role_id, float(aff_delta), false)

	if not commit_atomic():
		_restore_snapshot(snap)
		return {"ok": false, "err": "save_failed", "msg": "保存失败，已回滚，请重试"}

	_record_op_settled(op_id)
	return {
		"ok": true,
		"experience": false,
		"aff_delta": aff_delta,
		"first_bonus": first_bonus,
		"date": eff,
	}


func _apply_interaction_memory(rs: Dictionary, role_id: String, action_id: String, eff_date: String, payload: Dictionary) -> void:
	if action_id == "chat":
		var topic_id := String(payload.get("topic_id", ""))
		var opt_id := String(payload.get("option_id", ""))
		var revisit := String(payload.get("revisit", ""))
		if topic_id != "":
			rs["last_topic"] = topic_id
			var rec: Array = rs.get("recent_topics", [])
			rec.erase(topic_id)
			rec.append(topic_id)
			while rec.size() > 3:
				rec.pop_front()
			rs["recent_topics"] = rec
		if opt_id != "":
			rs["last_choice"] = opt_id
			var ch: Dictionary = rs.get("choice_history", {})
			ch[opt_id] = true
			rs["choice_history"] = ch
		if revisit != "":
			rs["pending_chat_revisit"] = revisit
	elif action_id == "pat":
		var pats: Array = DetailContent.get_role(role_id).get("pat_reactions", [])
		if not pats.is_empty():
			rs["pat_idx"] = (int(rs.get("pat_idx", 0)) + 1) % pats.size()
	elif action_id == "view":
		var ending_id := String(payload.get("ending_id", ""))
		var revisit := String(payload.get("revisit", ""))
		if ending_id != "":
			var endings: Dictionary = rs.get("scenic_endings", {})
			if not endings.has(ending_id):
				endings[ending_id] = eff_date
				rs["scenic_endings"] = endings
		if revisit != "":
			rs["pending_scenic_revisit"] = revisit
			rs["pending_scenic_date"] = eff_date


## 抽取聊天话题：首次优先第一条（Kimi 车票话题），前两次不重复
func pick_chat_topic(role_id: String) -> Dictionary:
	var topics: Array = DetailContent.get_role(role_id).get("chat_topics", [])
	if topics.is_empty():
		return {}
	var rs := get_active_role_state(role_id)
	var rec: Array = rs.get("recent_topics", [])
	# 全新档案第一次必选第一条（Kimi 的车票话题）
	if rec.is_empty():
		return topics[0]
	var last_id := String(rs.get("last_topic", ""))
	# 优先未聊过的话题
	var unseen: Array = []
	for t in topics:
		if not rec.has(String(t["id"])):
			unseen.append(t)
	if not unseen.is_empty():
		return unseen[0]
	# 全聊过后避开上一条
	var pool: Array = []
	for t in topics:
		if String(t["id"]) != last_id:
			pool.append(t)
	if pool.is_empty():
		return topics[0]
	return pool[randi() % pool.size()]


## 进入详情时消耗一条待触发回访（次日风景回访优先于聊天回访；每次进入最多播一条）
func pop_entry_revisit(role_id: String) -> String:
	var rs := get_active_role_state(role_id)
	var eff := effective_date()
	var sc_rev := String(rs.get("pending_scenic_revisit", ""))
	var sc_date := String(rs.get("pending_scenic_date", ""))
	# 次日（或之后）优先播风景回访；当天也允许在重启后若无聊天回访或跨日时播
	if sc_rev != "" and (sc_date == "" or eff > sc_date):
		rs["pending_scenic_revisit"] = ""
		rs["pending_scenic_date"] = ""
		if not is_experience_mode():
			commit_atomic()
		return sc_rev
	var ch_rev := String(rs.get("pending_chat_revisit", ""))
	if ch_rev != "":
		rs["pending_chat_revisit"] = ""
		if not is_experience_mode():
			commit_atomic()
		return ch_rev
	return ""


## 查看风景时的开场细节台词（根据已有记忆分支，不假定玩家选过车票）
func get_scenic_intro(role_id: String) -> String:
	var sc: Dictionary = DetailContent.get_role(role_id).get("scenic", {})
	var intros: Dictionary = sc.get("intro_by_memory", {})
	var rs := get_active_role_state(role_id)
	var last_choice := String(rs.get("last_choice", ""))
	if last_choice != "" and intros.has(last_choice):
		return String(intros[last_choice])
	var hist: Dictionary = rs.get("choice_history", {})
	for k in intros.keys():
		if k != "default" and bool(hist.get(k, false)):
			return String(intros[k])
	return String(intros.get("default", ""))


## 获取 Lv.9 短笺正文（引用已发生的互动，无记录走通用版）
func get_shift_end_note_text(role_id: String) -> String:
	var note: Dictionary = DetailContent.get_role(role_id).get("shift_end_note", {})
	var by_mem: Dictionary = note.get("by_memory", {})
	var rs := get_active_role_state(role_id)
	var hist: Dictionary = rs.get("choice_history", {})
	var last_c := String(rs.get("last_choice", ""))
	if last_c != "" and by_mem.has(last_c):
		return String(by_mem[last_c])
	for k in by_mem.keys():
		if bool(hist.get(k, false)):
			return String(by_mem[k])
	return String(note.get("default", ""))


## 领取单档或一键领取（共用同一流程、一次写盘、幂等不重复发放、不强制换装）
func claim_rewards(role_id: String, reward_ids: Array) -> Dictionary:
	if not DetailContent.has_role(role_id):
		return {"ok": false, "err": "unsupported_role"}
	if is_experience_mode():
		return {"ok": false, "err": "experience_mode", "msg": "体验中，不消耗、不保存进度"}
	var snap := _snapshot_all()
	var rs := get_real_role_state(role_id)
	var claimed_now: Array = []
	for rid_raw in reward_ids:
		var rid := String(rid_raw)
		if is_reward_claimed(role_id, rid):
			continue
		if not is_reward_eligible(role_id, rid):
			continue
		(rs["claimed_rewards"] as Dictionary)[rid] = true
		claimed_now.append(rid)
	if claimed_now.is_empty():
		return {"ok": false, "err": "nothing_to_claim"}
	if not commit_atomic():
		_restore_snapshot(snap)
		return {"ok": false, "err": "save_failed", "msg": "保存失败，已回滚，请重试"}
	return {"ok": true, "claimed": claimed_now}


func claim_all_rewards(role_id: String) -> Dictionary:
	var ids: Array = []
	for t in DetailContent.REWARD_TIERS:
		ids.append(String(t["id"]))
	return claim_rewards(role_id, ids)


## 穿戴外观（已解锁才允许确认；体验模式下仅写入临时影子状态）
func equip_outfit(role_id: String, outfit_id: String) -> Dictionary:
	if not is_outfit_unlocked(role_id, outfit_id):
		return {"ok": false, "err": "locked"}
	if is_experience_mode():
		var trs := get_active_role_state(role_id)
		trs["outfit"] = outfit_id
		return {"ok": true, "experience": true, "msg": "体验中，不消耗、不保存进度"}
	var snap := _snapshot_all()
	var rs := get_real_role_state(role_id)
	rs["outfit"] = outfit_id
	if not commit_atomic():
		_restore_snapshot(snap)
		return {"ok": false, "err": "save_failed", "msg": "保存失败，请重试"}
	return {"ok": true, "experience": false}


func toggle_frame(role_id: String) -> Dictionary:
	if not is_frame_unlocked(role_id):
		return {"ok": false, "err": "locked"}
	if is_experience_mode():
		var trs := get_active_role_state(role_id)
		trs["frame_enabled"] = not bool(trs.get("frame_enabled", false))
		return {"ok": true, "experience": true, "enabled": bool(trs["frame_enabled"])}
	var snap := _snapshot_all()
	var rs := get_real_role_state(role_id)
	rs["frame_enabled"] = not bool(rs.get("frame_enabled", false))
	if not commit_atomic():
		_restore_snapshot(snap)
		return {"ok": false, "err": "save_failed"}
	return {"ok": true, "experience": false, "enabled": bool(rs["frame_enabled"])}


func toggle_greet_enabled(role_id: String) -> Dictionary:
	if not is_note_unlocked(role_id):
		return {"ok": false, "err": "locked"}
	if is_experience_mode():
		var trs := get_active_role_state(role_id)
		trs["greet_enabled"] = not bool(trs.get("greet_enabled", true))
		return {"ok": true, "experience": true, "enabled": bool(trs["greet_enabled"])}
	var snap := _snapshot_all()
	var rs := get_real_role_state(role_id)
	rs["greet_enabled"] = not bool(rs.get("greet_enabled", true))
	if not commit_atomic():
		_restore_snapshot(snap)
		return {"ok": false, "err": "save_failed"}
	return {"ok": true, "experience": false, "enabled": bool(rs["greet_enabled"])}


func toggle_voice_fav(role_id: String, voice_key: String) -> Dictionary:
	if not is_voice_key_unlocked(role_id, voice_key):
		return {"ok": false, "err": "locked"}
	if is_experience_mode():
		var trs := get_active_role_state(role_id)
		var tfavs: Dictionary = trs.get("voice_favs", {})
		if tfavs.has(voice_key):
			tfavs.erase(voice_key)
		else:
			tfavs[voice_key] = true
		trs["voice_favs"] = tfavs
		return {"ok": true, "experience": true, "fav": tfavs.has(voice_key)}
	var snap := _snapshot_all()
	var rs := get_real_role_state(role_id)
	var favs: Dictionary = rs.get("voice_favs", {})
	if favs.has(voice_key):
		favs.erase(voice_key)
	else:
		favs[voice_key] = true
	rs["voice_favs"] = favs
	if not commit_atomic():
		_restore_snapshot(snap)
		return {"ok": false, "err": "save_failed"}
	return {"ok": true, "experience": false, "fav": favs.has(voice_key)}


func is_voice_fav(role_id: String, voice_key: String) -> bool:
	var rs := get_active_role_state(role_id)
	return bool((rs.get("voice_favs", {}) as Dictionary).get(voice_key, false))


func mark_chapter_warned(role_id: String, ch_num: int) -> bool:
	var ch_key := "ch%d" % ch_num
	var rs := get_active_role_state(role_id)
	var cw: Dictionary = rs.get("chapter_warned", {})
	if bool(cw.get(ch_key, false)):
		return false
	cw[ch_key] = true
	rs["chapter_warned"] = cw
	if not is_experience_mode():
		commit_atomic()
	return true


## ---- 语音鉴赏索引与权限（整数排序、不双计、九章不提前泄露）----
func get_voice_catalog(role_id: String) -> Array:
	if voice_catalog_cache.has(role_id):
		return voice_catalog_cache[role_id]
	var lines_map: Dictionary = host.DIALOGUE_VOICES.get("lines", {})
	var prefix := role_id + "/ch"
	var items: Array = []
	for key_raw in lines_map.keys():
		var k := String(key_raw)
		if not k.begins_with(prefix):
			continue
		var parts := k.split("/")
		if parts.size() != 3 or parts[0] != role_id or not parts[1].begins_with("ch"):
			continue
		var ch_str := parts[1].substr(2)
		if not ch_str.is_valid_int() or not parts[2].is_valid_int():
			continue
		var entry: Dictionary = lines_map[k]
		var audio_val = entry.get("audio", null)
		if audio_val == null or String(audio_val) == "":
			continue
		var ch_num := ch_str.to_int()
		var line_num := parts[2].to_int()
		items.append({
			"key": k,
			"role": role_id,
			"chapter": ch_num,
			"line_idx": line_num,
			"speaker": String(entry.get("speaker", "")),
			"text": String(entry.get("text", "")),
			"audio": "res://" + String(audio_val),
		})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["chapter"]) != int(b["chapter"]):
			return int(a["chapter"]) < int(b["chapter"])
		return int(a["line_idx"]) < int(b["line_idx"])
	)
	voice_catalog_cache[role_id] = items
	return items


func is_chapter_unlocked_for_role(role_id: String, ch_num: int) -> bool:
	if is_experience_mode():
		return true
	var chapters: Array = host.CHARACTER_STORIES.get(role_id, host.STORY_LIST)
	var idx := ch_num - 1
	if idx < 0 or idx >= chapters.size():
		return false
	var item: Dictionary = chapters[idx]
	var need_pts := int(item.get("unlockPts", 0))
	if need_pts > 0:
		return int(host.affection_pts(role_id)) >= need_pts
	return int(host.affection_lv(role_id)) >= int(item.get("unlockLv", 99))


func chapter_unlock_hint(role_id: String, ch_num: int) -> String:
	var chapters: Array = host.CHARACTER_STORIES.get(role_id, host.STORY_LIST)
	var idx := ch_num - 1
	if idx < 0 or idx >= chapters.size():
		return "未解锁"
	var item: Dictionary = chapters[idx]
	var need_pts := int(item.get("unlockPts", 0))
	if need_pts > 0:
		return "好感 %d 解锁" % need_pts
	return "好感 Lv.%d 解锁" % int(item.get("unlockLv", 99))


func is_voice_key_unlocked(role_id: String, voice_key: String) -> bool:
	var parts := voice_key.split("/")
	if parts.size() != 3 or parts[0] != role_id or not parts[1].begins_with("ch"):
		return false
	return is_chapter_unlocked_for_role(role_id, parts[1].substr(2).to_int())


## 有界缓存音频加载（限制 VOICE_CACHE_LIMIT，不一次性解码全库）
func load_voice_stream_bounded(voice_key: String) -> AudioStream:
	if voice_key == "":
		return null
	if host.voice_cache.has(voice_key):
		voice_lru_order.erase(voice_key)
		voice_lru_order.append(voice_key)
		return host.voice_cache[voice_key]
	var entry: Dictionary = host.DIALOGUE_VOICES.get("lines", {}).get(voice_key, {})
	var audio_path = entry.get("audio")
	if audio_path == null or String(audio_path) == "":
		return null
	var path := "res://" + String(audio_path)
	if not ResourceLoader.exists(path):
		return null
	var st: AudioStream = load(path)
	if st == null:
		return null
	host.voice_cache[voice_key] = st
	voice_lru_order.append(voice_key)
	while voice_lru_order.size() > VOICE_CACHE_LIMIT:
		var old_k: String = String(voice_lru_order.pop_front())
		host.voice_cache.erase(old_k)
	return st


## ---- 全局偏好与实时生效 ----
func get_typing_cps() -> float:
	return float(TYPING_SPEED_CPS.get(String(prefs.get("typing_speed", "normal")), 30.0))


func effective_bgm_vol() -> float:
	if cli_mute_session or bool(prefs.get("mute_bgm", false)):
		return 0.0
	return clampf(float(prefs.get("vol_bgm", 1.0)), 0.0, 1.0)


func effective_sfx_vol() -> float:
	if cli_mute_session or bool(prefs.get("mute_sfx", false)):
		return 0.0
	return clampf(float(prefs.get("vol_sfx", 1.0)), 0.0, 1.0)


func effective_voice_vol() -> float:
	if cli_mute_session or cli_voiceoff_session or bool(prefs.get("mute_voice", false)):
		return 0.0
	return clampf(float(prefs.get("vol_voice", 1.0)), 0.0, 1.0)


func apply_audio_settings() -> void:
	# BGM：实时更新 volume_db，不重置播放位置
	if host.bgm_player != null:
		var bv := effective_bgm_vol()
		if bv <= 0.001:
			host.bgm_player.volume_db = -80.0
		else:
			host.bgm_player.volume_db = -9.0 + linear_to_db(bv)
	# 语音：关闭时立刻停播，不阻断字幕与剧情推进
	var vv := effective_voice_vol()
	host.voice_on = (vv > 0.001)
	if host.voice_player != null:
		if vv <= 0.001:
			host.voice_player.volume_db = -80.0
			host.voice_player.stop()
		else:
			host.voice_player.volume_db = -2.0 + linear_to_db(vv)


func set_pref(key: String, value, save_now := true) -> void:
	if not default_prefs().has(key):
		return
	prefs[key] = value
	apply_audio_settings()
	if save_now:
		commit_atomic()


func reset_prefs_to_default() -> void:
	prefs = default_prefs()
	apply_audio_settings()
	commit_atomic()


## ---- ConfigFile 读写（并入 user://affection.cfg 独立分区，保证单次提交）----
func valid_bay(data) -> bool:
	if typeof(data)!=TYPE_DICTIONARY or data.size()>240: return false
	for k in data:
		if typeof(k)!=TYPE_STRING or k.length()>48: return false
		var v=data[k]
		if k in ["lead","login","day","won"] or k.begins_with("birthday_") or k.begins_with("date_") or k.begins_with("mail_") or k.begins_with("gift_") or k.begins_with("seen_"):
			if typeof(v)!=TYPE_STRING or v.length()>90: return false
			if k=="lead" and not host.PLANTS.has(v): return false
		elif typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(v)) or v<0 or v>10000000000 or v!=floor(v): return false
	return true

func write_to_config(cfg: ConfigFile) -> void:
	cfg.set_value("detail_meta","bay",JSON.stringify(meta.get("bay",{})))
	cfg.set_value("detail_meta", "ver", int(meta.get("ver", DETAIL_DATA_VER)))
	cfg.set_value("detail_meta", "last_settle_date", String(meta.get("last_settle_date", "")))
	var valid_role_ids: Array = []
	for role_id in roles.keys():
		var rks := String(role_id)
		if host == null or host.PLANT_ORDER.has(rks):
			valid_role_ids.append(rks)
	cfg.set_value("detail_meta", "roles_count", valid_role_ids.size())
	for pk in default_prefs().keys():
		cfg.set_value("detail_prefs", pk, prefs.get(pk, default_prefs()[pk]))
	for rks in valid_role_ids:
		var rs := get_real_role_state(rks)
		cfg.set_value("detail_roles", rks, JSON.stringify(rs))
	cfg.set_value("detail_eof", "complete", 1)


func verify_config_sections(cfg: ConfigFile) -> bool:
	var raw_bay=cfg.get_value("detail_meta","bay","{}")
	if typeof(raw_bay)!=TYPE_STRING or not valid_bay(JSON.parse_string(raw_bay)): return false
	if not cfg.has_section("detail_meta") or not cfg.has_section("detail_prefs"):
		return false
	if not cfg.has_section_key("detail_meta", "ver") or not cfg.has_section_key("detail_meta", "last_settle_date"):
		return false
	var dm_ver = cfg.get_value("detail_meta", "ver", null)
	if (typeof(dm_ver) != TYPE_INT and typeof(dm_ver) != TYPE_FLOAT) or int(dm_ver) != DETAIL_DATA_VER:
		return false
	if typeof(cfg.get_value("detail_meta", "last_settle_date", null)) != TYPE_STRING:
		return false
	var dp := default_prefs()
	for pk in dp.keys():
		if not cfg.has_section_key("detail_prefs", String(pk)):
			return false
		var pv = cfg.get_value("detail_prefs", String(pk), null)
		if typeof(dp[pk]) == TYPE_BOOL:
			if typeof(pv) != TYPE_BOOL:
				return false
		elif typeof(dp[pk]) == TYPE_FLOAT:
			if typeof(pv) != TYPE_INT and typeof(pv) != TYPE_FLOAT:
				return false
			var pvf := float(pv)
			if is_nan(pvf) or is_inf(pvf) or pvf < 0.0 or pvf > 1.0:
				return false
		elif String(pk) == "typing_speed":
			if typeof(pv) != TYPE_STRING or not TYPING_SPEED_CPS.has(String(pv)):
				return false
	var actual_roles := 0
	if cfg.has_section("detail_roles"):
		for rk in cfg.get_section_keys("detail_roles"):
			var rks := String(rk)
			if host != null and not host.PLANT_ORDER.has(rks):
				return false
			var raw_val = cfg.get_value("detail_roles", rks, null)
			if typeof(raw_val) != TYPE_STRING:
				return false
			var parsed = JSON.parse_string(String(raw_val))
			if typeof(parsed) != TYPE_DICTIONARY:
				return false
			if validate_role_state_dict(rks, parsed) != "ok":
				return false
			actual_roles += 1
	if cfg.has_section_key("detail_meta", "roles_count"):
		var rc_val = cfg.get_value("detail_meta", "roles_count", -1)
		if (typeof(rc_val) != TYPE_INT and typeof(rc_val) != TYPE_FLOAT) or int(rc_val) != actual_roles:
			return false
		if not cfg.has_section_key("detail_eof", "complete") or int(cfg.get_value("detail_eof", "complete", 0)) != 1:
			return false
	return true


func validate_role_state_dict(_role_id: String, rs: Dictionary) -> String:
	if rs.is_empty():
		return "v4 角色详情数据为空"
	var def := default_role_state()
	for k in def.keys():
		if not rs.has(k):
			return "v4 角色详情缺少核心字段: " + String(k)
		var dv = def[k]
		var sv = rs[k]
		var dt := typeof(dv)
		if dt == TYPE_BOOL:
			if typeof(sv) != TYPE_BOOL:
				return "v4 角色详情布尔字段类型错误: " + String(k)
		elif dt == TYPE_STRING:
			if typeof(sv) != TYPE_STRING:
				return "v4 角色详情字符串字段类型错误: " + String(k)
		elif dt == TYPE_DICTIONARY:
			if typeof(sv) != TYPE_DICTIONARY:
				return "v4 角色详情字典字段类型错误: " + String(k)
		elif dt == TYPE_ARRAY:
			if typeof(sv) != TYPE_ARRAY:
				return "v4 角色详情数组字段类型错误: " + String(k)
		elif dt == TYPE_INT:
			if typeof(sv) != TYPE_INT and typeof(sv) != TYPE_FLOAT:
				return "v4 角色详情整数字段类型错误: " + String(k)
			var sf := float(sv)
			if is_nan(sf) or is_inf(sf) or sf < 0.0 or sf != float(int(sf)):
				return "v4 角色详情整数字段数值非法: " + String(k)
	var out_id := String(rs.get("outfit", ""))
	if not ["default", "daily", "formal"].has(out_id):
		return "v4 角色服装字段非法"
	return "ok"


func validate_v4_detail_dict(det: Dictionary) -> String:
	if typeof(det.get("meta"))==TYPE_DICTIONARY and not valid_bay(det.meta.get("bay",{})): return "星湾数据异常"
	if det.is_empty():
		return "v4 存档详情分区为空"
	if not det.has("ver"):
		return "v4 详情分区缺少版本号"
	var raw_dv = det["ver"]
	if typeof(raw_dv) != TYPE_INT and typeof(raw_dv) != TYPE_FLOAT:
		return "v4 详情版本号类型错误"
	var dv_f := float(raw_dv)
	if is_nan(dv_f) or is_inf(dv_f) or dv_f != float(int(dv_f)) or int(dv_f) != DETAIL_DATA_VER:
		return "v4 详情版本号不支持"
	if not det.has("meta") or typeof(det["meta"]) != TYPE_DICTIONARY:
		return "v4 详情分区缺少 meta"
	var m: Dictionary = det["meta"]
	if not m.has("ver") or (typeof(m["ver"]) != TYPE_INT and typeof(m["ver"]) != TYPE_FLOAT):
		return "v4 详情 meta 缺少 ver"
	var mv_f := float(m["ver"])
	if is_nan(mv_f) or is_inf(mv_f) or mv_f != float(int(mv_f)) or int(mv_f) != DETAIL_DATA_VER:
		return "v4 详情 meta 版本非法"
	if not m.has("last_settle_date") or typeof(m["last_settle_date"]) != TYPE_STRING:
		return "v4 详情 meta 缺少结算日期"
	if not det.has("prefs") or typeof(det["prefs"]) != TYPE_DICTIONARY:
		return "v4 详情分区缺少 prefs"
	var p: Dictionary = det["prefs"]
	if p.is_empty():
		return "v4 详情 prefs 为空"
	var dp := default_prefs()
	for pk in dp.keys():
		if not p.has(pk):
			return "v4 详情 prefs 缺少核心字段: " + String(pk)
		var pv = p[pk]
		if typeof(dp[pk]) == TYPE_BOOL:
			if typeof(pv) != TYPE_BOOL:
				return "v4 详情 prefs 布尔类型错误"
		elif typeof(dp[pk]) == TYPE_FLOAT:
			if typeof(pv) != TYPE_INT and typeof(pv) != TYPE_FLOAT:
				return "v4 详情 prefs 音量类型错误"
			var pvf := float(pv)
			if is_nan(pvf) or is_inf(pvf) or pvf < 0.0 or pvf > 1.0:
				return "v4 详情 prefs 音量数值非法"
		elif String(pk) == "typing_speed":
			if typeof(pv) != TYPE_STRING or not TYPING_SPEED_CPS.has(String(pv)):
				return "v4 详情打字速度非法"
	if not det.has("roles") or typeof(det["roles"]) != TYPE_DICTIONARY:
		return "v4 详情分区缺少 roles"
	var rs_map: Dictionary = det["roles"]
	for rk in rs_map.keys():
		var rks := String(rk)
		if host != null and not host.PLANT_ORDER.has(rks):
			return "v4 详情包含未知角色: " + rks
		if typeof(rs_map[rk]) != TYPE_DICTIONARY:
			return "v4 详情角色状态类型错误"
		var r_err := validate_role_state_dict(rks, rs_map[rk])
		if r_err != "ok":
			return r_err
	return "ok"


func read_from_config(cfg: ConfigFile) -> void:
	meta = {
		"bay": JSON.parse_string(cfg.get_value("detail_meta","bay","{}")),
		"ver": int(cfg.get_value("detail_meta", "ver", DETAIL_DATA_VER)),
		"last_settle_date": String(cfg.get_value("detail_meta", "last_settle_date", "")),
	}
	var dp := default_prefs()
	prefs = dp.duplicate(true)
	if cfg.has_section("detail_prefs"):
		for pk in dp.keys():
			if cfg.has_section_key("detail_prefs", pk):
				prefs[pk] = cfg.get_value("detail_prefs", pk, dp[pk])
	if not TYPING_SPEED_CPS.has(String(prefs.get("typing_speed", "normal"))):
		prefs["typing_speed"] = "normal"
	prefs["vol_bgm"] = clampf(float(prefs.get("vol_bgm", 1.0)), 0.0, 1.0)
	prefs["vol_sfx"] = clampf(float(prefs.get("vol_sfx", 1.0)), 0.0, 1.0)
	prefs["vol_voice"] = clampf(float(prefs.get("vol_voice", 1.0)), 0.0, 1.0)
	roles.clear()
	if cfg.has_section("detail_roles"):
		for rk in cfg.get_section_keys("detail_roles"):
			var raw := String(cfg.get_value("detail_roles", rk, ""))
			var parsed = JSON.parse_string(raw)
			if typeof(parsed) == TYPE_DICTIONARY:
				roles[String(rk)] = _sanitize_role_state(String(rk), parsed)
	apply_audio_settings()


func _sanitize_role_state(role_id: String, src: Dictionary) -> Dictionary:
	var dst := default_role_state()
	dst["daily_date"] = String(src.get("daily_date", ""))
	var dd = src.get("daily_done", {})
	if typeof(dd) == TYPE_DICTIONARY:
		for ak in ["chat", "present", "pat", "view"]:
			if bool(dd.get(ak, false)):
				(dst["daily_done"] as Dictionary)[ak] = true
	var cr = src.get("claimed_rewards", {})
	if typeof(cr) == TYPE_DICTIONARY:
		for tier in DetailContent.REWARD_TIERS:
			var tid := String(tier["id"])
			if bool(cr.get(tid, false)):
				(dst["claimed_rewards"] as Dictionary)[tid] = true
	var out_id := String(src.get("outfit", "default"))
	if ["default", "daily", "formal"].has(out_id):
		dst["outfit"] = out_id
	dst["frame_enabled"] = bool(src.get("frame_enabled", false))
	dst["greet_enabled"] = bool(src.get("greet_enabled", true))
	var vf = src.get("voice_favs", {})
	if typeof(vf) == TYPE_DICTIONARY:
		for vk in vf.keys():
			if bool(vf[vk]) and String(vk).begins_with(role_id + "/ch"):
				(dst["voice_favs"] as Dictionary)[String(vk)] = true
	var cw = src.get("chapter_warned", {})
	if typeof(cw) == TYPE_DICTIONARY:
		for ck in cw.keys():
			if bool(cw[ck]):
				(dst["chapter_warned"] as Dictionary)[String(ck)] = true
	dst["last_topic"] = String(src.get("last_topic", ""))
	var rt = src.get("recent_topics", [])
	if typeof(rt) == TYPE_ARRAY:
		var clean_rt: Array = []
		for item in rt:
			clean_rt.append(String(item))
		dst["recent_topics"] = clean_rt
	dst["last_choice"] = String(src.get("last_choice", ""))
	var ch = src.get("choice_history", {})
	if typeof(ch) == TYPE_DICTIONARY:
		for hk in ch.keys():
			if bool(ch[hk]):
				(dst["choice_history"] as Dictionary)[String(hk)] = true
	dst["pending_chat_revisit"] = String(src.get("pending_chat_revisit", ""))
	dst["pending_scenic_revisit"] = String(src.get("pending_scenic_revisit", ""))
	dst["pending_scenic_date"] = String(src.get("pending_scenic_date", ""))
	var se = src.get("scenic_endings", {})
	if typeof(se) == TYPE_DICTIONARY:
		for ek in se.keys():
			(dst["scenic_endings"] as Dictionary)[String(ek)] = String(se[ek])
	dst["pat_idx"] = maxi(0, int(src.get("pat_idx", 0)))
	return dst


## ---- 导出 / 导入（dafeiyu-save v4，兼容 v3 旧档）----
func to_export_dict() -> Dictionary:
	return {
		"ver": DETAIL_DATA_VER,
		"meta": meta.duplicate(true),
		"prefs": prefs.duplicate(true),
		"roles": roles.duplicate(true),
	}


func import_from_save_dict(d: Dictionary) -> void:
	var ver := int(d.get("ver", 3))
	if ver >= 4 and typeof(d.get("detail", null)) == TYPE_DICTIONARY:
		var det: Dictionary = d["detail"]
		var m = det.get("meta", {})
		meta = {
			"bay": m.get("bay",{}).duplicate(true),
			"ver": DETAIL_DATA_VER,
			"last_settle_date": String(m.get("last_settle_date", "")) if typeof(m) == TYPE_DICTIONARY else "",
		}
		var dp := default_prefs()
		prefs = dp.duplicate(true)
		var p = det.get("prefs", {})
		if typeof(p) == TYPE_DICTIONARY:
			for pk in dp.keys():
				if p.has(pk):
					prefs[pk] = p[pk]
		if not TYPING_SPEED_CPS.has(String(prefs.get("typing_speed", "normal"))):
			prefs["typing_speed"] = "normal"
		prefs["vol_bgm"] = clampf(float(prefs.get("vol_bgm", 1.0)), 0.0, 1.0)
		prefs["vol_sfx"] = clampf(float(prefs.get("vol_sfx", 1.0)), 0.0, 1.0)
		prefs["vol_voice"] = clampf(float(prefs.get("vol_voice", 1.0)), 0.0, 1.0)
		roles.clear()
		var rs_map = det.get("roles", {})
		if typeof(rs_map) == TYPE_DICTIONARY:
			for rk in rs_map.keys():
				var rks := String(rk)
				if host.PLANTS.has(rks) and typeof(rs_map[rk]) == TYPE_DICTIONARY:
					roles[rks] = _sanitize_role_state(rks, rs_map[rk])
	else:
		# 旧版 v3 存档导入：不跨存档混合新收集项，重置新详情状态为干净默认值
		meta = {"ver": DETAIL_DATA_VER, "last_settle_date": ""}
		prefs = default_prefs()
		roles.clear()
	trial_roles.clear()
	apply_audio_settings()
