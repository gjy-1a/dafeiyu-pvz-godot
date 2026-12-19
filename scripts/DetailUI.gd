extends RefCounted

const DetailContent := preload("res://scripts/DetailContent.gd")
const DetailState := preload("res://scripts/DetailState.gd")

const W := 1000.0
const H := 640.0

var host: Node = null
var state: DetailState = null

## 当前活动角色 ID（用于切换角色时清理瞬态状态）
var active_role := ""

## 对话框状态（支持逐字打字、多句翻页、聊天选项与回访）
var dlg_lines: Array = []
var dlg_idx := 0
var dlg_type_t := 0.0
var dlg_user_driven := false

## 聊天状态："" | "choosing" | "replying"
var chat_stage := ""
var chat_topic: Dictionary = {}
var chat_chosen_opt: Dictionary = {}
var chat_op_id := ""

## 送礼弹窗状态
var modal := "" # "" | "present" | "giftbox" | "note" | "card_preview"
var gift_selected := "handwritten_note"
var gift_op_id := ""

## 轻抚状态
var pat_active := false
var pat_op_id := ""
var pat_gesture_started := false
var pat_gesture_hit := false
var pat_gesture_settled := false
var pat_pause_t := 0.0
var sparkles: Array = []

## 看风景状态
var scenic_active := false
var scenic_phase := 0 # 0=intro, 1=question/choice, 2=reply, 3=card
var scenic_t := 0.0
var scenic_fade := 0.0
var scenic_op_id := ""
var scenic_intro_text := ""
var scenic_chosen: Dictionary = {}
var scenic_last_gain := 0
var scenic_last_date := ""
var scenic_settled := false

## 礼盒 / 纪念册弹窗状态
var giftbox_tab := "rewards" # "rewards" | "album"
var preview_card_ending := ""
var album_scroll := 0.0

## 语音鉴赏状态
var voice_filter_mode := "all" # "all" | "fav"
var voice_filter_ch := 0       # 0=全章, 1..9
var voice_scroll := 0.0
var voice_playing_key := ""
var voice_playing_text := ""
var voice_playing_len := 0.0
var voice_playing_pos := 0.0
var voice_autoplay := false
var voice_play_gen := 0
var voice_was_playing := false

## 换装预览状态
var dress_preview_id := ""

## 触摸/拖动追踪（防滑动误触与支持滑条拖动）
var ptr_down := false
var ptr_start := Vector2.ZERO
var ptr_last := Vector2.ZERO
var ptr_dragged := false
var active_slider := "" # "" | "vol_bgm" | "vol_sfx" | "vol_voice"
var scroll_target := "" # "" | "voice" | "album"

## 渲染状态缓存
var last_art: Texture2D
var fade_art: Texture2D
var fade_age=0.0
var stage_sprite_rect := Rect2(0, 0, W, H)
var outfit_tex_cache: Dictionary = {}
var op_seq := 0


func _init(p_host: Node, p_state: DetailState) -> void:
	host = p_host
	state = p_state


func _next_op_id(prefix: String) -> String:
	op_seq += 1
	return "%s_%d_%d" % [prefix, Time.get_ticks_msec(), op_seq]


func is_active_for(role_id: String) -> bool:
	return DetailContent.has_role(role_id)


func on_open_detail(role_id: String) -> void:
	reset_transient(true)
	active_role = role_id
	if not is_active_for(role_id):
		return
	var revisit := state.pop_entry_revisit(role_id)
	if revisit != "":
		set_dialog([revisit], false)
	else:
		set_dialog(_default_greeting_lines(role_id), false)


func on_close_detail() -> void:
	last_art=null
	fade_art=null
	stop_voice_gallery()
	reset_transient(true)


func on_switch_role(role_id: String) -> void:
	if role_id == active_role:
		return
	stop_voice_gallery()
	reset_transient(true)
	active_role = role_id
	if is_active_for(role_id):
		set_dialog(_default_greeting_lines(role_id), false)


func on_app_background() -> void:
	stop_voice_gallery()


func reset_transient(clear_preview := true) -> void:
	chat_stage = ""
	chat_topic = {}
	chat_chosen_opt = {}
	chat_op_id = ""
	modal = ""
	gift_op_id = ""
	pat_active = false
	pat_op_id = ""
	pat_gesture_started = false
	pat_gesture_hit = false
	pat_gesture_settled = false
	pat_pause_t = 0.0
	scenic_active = false
	scenic_phase = 0
	scenic_t = 0.0
	scenic_fade = 0.0
	scenic_chosen = {}
	scenic_settled = false
	preview_card_ending = ""
	ptr_down = false
	ptr_dragged = false
	active_slider = ""
	scroll_target = ""
	if clear_preview:
		dress_preview_id = ""


func _default_greeting_lines(role_id: String) -> Array:
	var rs := state.get_active_role_state(role_id)
	if state.is_note_unlocked(role_id) and bool(rs.get("greet_enabled", true)):
		var greets: Array = DetailContent.get_role(role_id).get("lv9_greetings", [])
		if not greets.is_empty():
			var g_idx := (Time.get_date_dict_from_system().get("day", 1) as int) % greets.size()
			return (greets[g_idx] as Array).duplicate()
	var dd: Dictionary = host.CHAR_DETAIL.get(role_id, {})
	var base: Array = dd.get("dialog", ["我在。"])
	return base.duplicate()


func set_dialog(lines: Array, user_driven := true) -> void:
	dlg_lines = lines.duplicate()
	dlg_idx = 0
	dlg_type_t = 0.0
	dlg_user_driven = user_driven


func _current_dlg_text() -> String:
	if dlg_lines.is_empty():
		return ""
	return String(dlg_lines[clampi(dlg_idx, 0, dlg_lines.size() - 1)])


func _dlg_visible_chars() -> int:
	var txt := _current_dlg_text()
	var cps := state.get_typing_cps()
	if cps >= 9999.0:
		return txt.length()
	return mini(txt.length(), int(floor(dlg_type_t * cps)))


func _dlg_is_typing() -> bool:
	return _dlg_visible_chars() < _current_dlg_text().length()


func _dlg_complete_typing() -> void:
	dlg_type_t = 9999.0


func _spawn_sparkles(center: Vector2, count := 10) -> void:
	if bool(state.prefs.get("reduce_motion", false)):
		return
	for i in count:
		var ang := randf() * TAU
		var spd := randf_range(18.0, 56.0)
		sparkles.append({
			"pos": center + Vector2(randf_range(-24.0, 24.0), randf_range(-16.0, 16.0)),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 16.0),
			"r": randf_range(2.2, 5.2),
			"t": 0.0,
			"max": randf_range(0.55, 1.05),
			"col": Color("ffd6f0") if (i % 2 == 0) else Color("b99aff"),
		})


## ---- 每帧更新（打字机、光点、风景推进、语音连播进度）----
func tick(delta: float) -> void:
	fade_age+=delta
	if fade_age>.28: fade_art=null
	if not host.detail_open or not is_active_for(host.profile_sel):
		return
	if active_role != host.profile_sel:
		on_open_detail(host.profile_sel)
	dlg_type_t += delta
	if pat_pause_t > 0.0:
		pat_pause_t = maxf(0.0, pat_pause_t - delta)
	# 更新轻抚/风景光点
	for i in range(sparkles.size() - 1, -1, -1):
		var sp: Dictionary = sparkles[i]
		sp["t"] = float(sp["t"]) + delta
		sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * delta
		if float(sp["t"]) >= float(sp["max"]):
			sparkles.remove_at(i)
	# 风景淡入与自动推进（遇到选项必须停下）
	if scenic_active:
		var reduce := bool(state.prefs.get("reduce_motion", false))
		scenic_fade = 1.0 if reduce else minf(1.0, scenic_fade + delta * 3.0)
		scenic_t += delta
		var auto_adv := bool(state.prefs.get("scenic_auto", false))
		if scenic_phase == 0:
			if scenic_t >= 3.0 and (auto_adv or not _dlg_is_typing()):
				# 约 3 秒进入提问与选项（可提前点击加快）
				if scenic_t >= 3.2:
					_scenic_enter_question()
		elif scenic_phase == 1:
			# 遇到选项必须停下，计时暂停
			pass
		elif scenic_phase == 2:
			if scenic_t >= 3.0 and not _dlg_is_typing():
				_scenic_enter_card()
	# 语音鉴赏进度与连播推进
	_tick_voice_playback()


func _tick_voice_playback() -> void:
	if voice_playing_key == "":
		voice_was_playing = false
		return
	if host.voice_player == null:
		return
	if host.voice_player.playing:
		voice_was_playing = true
		voice_playing_pos = host.voice_player.get_playback_position()
		return
	# 播放自然结束
	if voice_was_playing:
		voice_was_playing = false
		var finished_gen := voice_play_gen
		var finished_key := voice_playing_key
		if voice_autoplay and host.detail_tab == "voice" and not host.story_reader_open and host.detail_open:
			_voice_play_next_in_list(finished_key, finished_gen)
		else:
			voice_playing_pos = voice_playing_len


## ---- 语音鉴赏播放控制 ----
func stop_voice_gallery() -> void:
	voice_play_gen += 1
	voice_autoplay = false
	voice_playing_key = ""
	voice_playing_text = ""
	voice_playing_len = 0.0
	voice_playing_pos = 0.0
	voice_was_playing = false
	host.voice_stop()


func _filtered_voice_items(role_id: String) -> Array:
	var all_items := state.get_voice_catalog(role_id)
	var out: Array = []
	for item in all_items:
		var ch := int(item["chapter"])
		if voice_filter_ch > 0 and ch != voice_filter_ch:
			continue
		var k := String(item["key"])
		var unlocked := state.is_chapter_unlocked_for_role(role_id, ch)
		if voice_filter_mode == "fav":
			# 未解锁章节隐藏收藏预览
			if not unlocked or not state.is_voice_fav(role_id, k):
				continue
		out.append(item)
	return out


func play_voice_entry(role_id: String, item: Dictionary, keep_autoplay := false) -> bool:
	var ch := int(item["chapter"])
	var k := String(item["key"])
	if not state.is_chapter_unlocked_for_role(role_id, ch):
		host.set_detail_toast("该章节未解锁（%s）" % state.chapter_unlock_hint(role_id, ch))
		return false
	if not keep_autoplay:
		# 保持用户当前的单句/连播开关状态
		pass
	voice_play_gen += 1
	var my_gen := voice_play_gen
	host.voice_stop()
	voice_was_playing = false
	voice_playing_key = k
	voice_playing_text = String(item["text"])
	voice_playing_pos = 0.0
	if state.mark_chapter_warned(role_id, ch):
		host.set_detail_toast("含第%d章剧情" % ch)
	var st := state.load_voice_stream_bounded(k)
	if st == null:
		voice_playing_len = 0.0
		host.set_detail_toast("该条音频资源缺失")
		return false
	voice_playing_len = maxf(0.1, st.get_length())
	if state.effective_voice_vol() <= 0.001:
		host.set_detail_toast("语音已静音（可在设置中开启），字幕已显示")
		return true
	if my_gen != voice_play_gen:
		return false
	host.voice_player.stream = st
	state.apply_audio_settings()
	host.voice_player.play()
	voice_was_playing = true
	return true


func _voice_play_next_in_list(cur_key: String, expected_gen: int, step := 1) -> void:
	if expected_gen != voice_play_gen:
		return
	var role_id := String(host.profile_sel)
	var list := _filtered_voice_items(role_id)
	var playable: Array = []
	for it in list:
		if state.is_chapter_unlocked_for_role(role_id, int(it["chapter"])):
			playable.append(it)
	if playable.is_empty():
		voice_autoplay = false
		return
	var cur_idx := -1
	for i in playable.size():
		if String(playable[i]["key"]) == cur_key:
			cur_idx = i
			break
	var next_idx := cur_idx + step
	if next_idx < 0 or next_idx >= playable.size():
		# 到末尾停止
		voice_autoplay = false
		voice_playing_pos = voice_playing_len
		return
	play_voice_entry(role_id, playable[next_idx], true)


## ---- 主动作分发（接管所有详情页按钮，无任何虚假占位）----
func handle_action(kind: String, _extra: Dictionary = {}) -> bool:
	var role_id := String(host.profile_sel)
	if not is_active_for(role_id):
		return false
	if active_role != role_id:
		on_open_detail(role_id)

	# 返回/关闭类
	if kind == "back":
		if handle_back():
			return true
		host.close_detail()
		return true

	# 页签切换
	if host.DETAIL_TABS.has(kind):
		if kind != "voice":
			stop_voice_gallery()
		if kind != "dress":
			dress_preview_id = ""
		pat_active = false
		scenic_active = false
		modal = ""
		chat_stage = ""
		if kind == "story":
			host.detail_tab = "story"
			host.story_list_open = true
			return true
		host.detail_tab = kind
		host.story_list_open = false
		if kind == "dress":
			dress_preview_id = state.get_equipped_outfit(role_id)
		elif kind == "voice":
			voice_scroll = 0.0
		return true

	# 顶部礼盒：打开本角色奖励总览与纪念册
	if kind == "gift" or kind == "album":
		stop_voice_gallery()
		pat_active = false
		chat_stage = ""
		modal = "giftbox"
		giftbox_tab = "album" if kind == "album" else "rewards"
		album_scroll = 0.0
		return true

	# 四格奖励
	if kind.begins_with("reward_"):
		var ridx := int(kind.substr(7))
		_handle_reward_slot_click(role_id, ridx)
		return true

	# 四个互动按钮
	if kind == "chat":
		_start_chat(role_id)
		return true
	if kind == "present":
		_open_present_modal(role_id)
		return true
	if kind == "pat":
		_start_pat(role_id)
		return true
	if kind == "view":
		_start_scenic(role_id)
		return true

	# 对话下一句
	if kind == "bubble_next":
		_advance_dialog(role_id)
		return true

	# 剧情卡沿用原阅读器（并停止语音鉴赏）
	if kind.begins_with("storycard_"):
		stop_voice_gallery()
		return false

	return false


## 返回键 / Esc 分层关闭（确认框 → 弹窗/子模式 → 子页签回互动 → 详情页）
func handle_back() -> bool:
	if not is_active_for(host.profile_sel):
		return false
	if preview_card_ending != "":
		preview_card_ending = ""
		modal = "giftbox"
		return true
	if modal != "":
		modal = ""
		return true
	if scenic_active:
		# 中途返回不扣次数不结算
		scenic_active = false
		scenic_fade = 0.0
		scenic_phase = 0
		return true
	if pat_active:
		pat_active = false
		pat_gesture_started = false
		return true
	if chat_stage != "":
		chat_stage = ""
		chat_topic = {}
		chat_chosen_opt = {}
		set_dialog(_default_greeting_lines(host.profile_sel), false)
		return true
	if host.detail_tab != "interact":
		if host.detail_tab == "voice":
			stop_voice_gallery()
		if host.detail_tab == "dress":
			dress_preview_id = ""
		host.detail_tab = "interact"
		return true
	return false


## ---- 1. 和她聊天 ----
func _start_chat(role_id: String) -> void:
	stop_voice_gallery()
	modal = ""
	pat_active = false
	scenic_active = false
	host.detail_tab = "interact"
	var topic := state.pick_chat_topic(role_id)
	if topic.is_empty():
		return
	chat_topic = topic
	chat_chosen_opt = {}
	chat_stage = "choosing"
	chat_op_id = _next_op_id("chat")
	set_dialog([String(topic["opening"])], true)


func _select_chat_option(role_id: String, opt_idx: int) -> void:
	if chat_stage != "choosing":
		return
	var opts: Array = chat_topic.get("options", [])
	if opt_idx < 0 or opt_idx >= opts.size():
		return
	chat_chosen_opt = opts[opt_idx]
	chat_stage = "replying"
	var replies: Array = chat_chosen_opt.get("reply", [])
	set_dialog(replies, true)
	# 若回应只有 1 句且到达末句，在玩家点完/进入末句时结算；这里设为在到达末句且展示完或点击确认时结算
	# 方案规定：到达分支末句时 +20；打开菜单、取消、快速点完文字都不能提前加分
	if dlg_lines.size() <= 1:
		_settle_chat_now(role_id)


func _settle_chat_now(role_id: String) -> void:
	if chat_op_id == "":
		return
	var oid := chat_op_id
	chat_op_id = ""
	var res := state.settle_interaction(role_id, "chat", oid, {
		"topic_id": String(chat_topic.get("id", "")),
		"option_id": String(chat_chosen_opt.get("id", "")),
		"revisit": String(chat_chosen_opt.get("revisit", "")),
	})
	if bool(res.get("ok", false)):
		if bool(res.get("experience", false)):
			host.set_detail_toast("体验中，不消耗、不保存进度")
		elif int(res.get("aff_delta", 0)) > 0:
			host.set_detail_toast("聊天完成 · 好感度 +%d" % int(res["aff_delta"]))
			host.sfx("sun")
		else:
			host.set_detail_toast("聊天完成（今日首奖已领）")
	elif String(res.get("msg", "")) != "":
		host.set_detail_toast(String(res["msg"]))


func _advance_dialog(role_id: String) -> void:
	if _dlg_is_typing():
		_dlg_complete_typing()
		return
	if chat_stage == "choosing":
		# 等待玩家选择选项，不能提前加分
		return
	if dlg_idx < dlg_lines.size() - 1:
		dlg_idx += 1
		dlg_type_t = 0.0
		if chat_stage == "replying" and dlg_idx >= dlg_lines.size() - 1:
			_settle_chat_now(role_id)
		return
	if chat_stage == "replying":
		_settle_chat_now(role_id)
		chat_stage = ""
		chat_topic = {}
		chat_chosen_opt = {}
		return
	# 普通问候循环下一句
	if dlg_lines.size() > 1:
		dlg_idx = (dlg_idx + 1) % dlg_lines.size()
		dlg_type_t = 0.0


## ---- 2. 赠送礼物 ----
func _open_present_modal(role_id: String) -> void:
	stop_voice_gallery()
	pat_active = false
	scenic_active = false
	chat_stage = ""
	host.detail_tab = "interact"
	modal = "present"
	gift_selected = String(DetailContent.UNIVERSAL_GIFT["id"])
	gift_op_id = _next_op_id("gift")


func _confirm_send_gift(role_id: String) -> void:
	var res := state.settle_interaction(role_id, "present", gift_op_id, {"gift_id": gift_selected})
	if not bool(res.get("ok", false)):
		host.set_detail_toast(String(res.get("msg", "无法送出礼物")))
		return
	modal = ""
	gift_op_id = ""
	var role_cfg := DetailContent.get_role(role_id)
	var reacts: Dictionary = role_cfg.get("gift_reactions", {})
	var lines: Array = reacts.get(gift_selected, ["谢谢你的礼物。"])
	set_dialog(lines, true)
	_spawn_sparkles(Vector2(430.0, 260.0), 14)
	if bool(res.get("experience", false)):
		host.set_detail_toast("体验中，不消耗、不保存进度")
	else:
		host.sfx("sun")
		var gain := int(res.get("aff_delta", 25))
		var left := int(res.get("tokens_left", 0))
		if bool(res.get("first_bonus", false)):
			host.set_detail_toast("送礼成功 · 好感 +%d（含首赠+15），余 %d 枚代币" % [gain, left])
		else:
			host.set_detail_toast("送礼成功 · 好感 +%d，余 %d 枚代币" % [gain, left])


## ---- 3. 轻抚她的头 ----
func _start_pat(role_id: String) -> void:
	stop_voice_gallery()
	modal = ""
	scenic_active = false
	chat_stage = ""
	host.detail_tab = "interact"
	pat_op_id = _next_op_id("pat")
	if bool(state.prefs.get("pat_direct", false)):
		_trigger_pat_success(role_id, _current_head_ellipse_screen(role_id)["center"])
		return
	pat_active = true
	pat_gesture_started = false
	pat_gesture_hit = false
	pat_gesture_settled = false


func _effective_stage_outfit_id(role_id: String) -> String:
	var oid := dress_preview_id if (host.detail_tab == "dress" and dress_preview_id != "") else state.get_equipped_outfit(role_id)
	if scenic_active:
		var o := DetailContent.get_outfit(role_id, oid)
		if bool(o.get("has_baked_ui", false)):
			var fb := String(DetailContent.get_role(role_id).get("scenic_fallback_outfit", "formal"))
			if fb != "":
				return fb
	return oid


func _current_head_ellipse_screen(role_id: String) -> Dictionary:
	var oid := _effective_stage_outfit_id(role_id)
	var o := DetailContent.get_outfit(role_id, oid)
	var hn: Array = o.get("head_norm", [0.45, 0.20, 0.14, 0.12])
	var r := _compute_outfit_rect(role_id, oid)
	return {
		"center": Vector2(r.position.x + r.size.x * float(hn[0]), r.position.y + r.size.y * float(hn[1])),
		"rx": r.size.x * float(hn[2]),
		"ry": r.size.y * float(hn[3]),
	}


func _point_in_head(role_id: String, pos: Vector2) -> bool:
	var el := _current_head_ellipse_screen(role_id)
	var c: Vector2 = el["center"]
	var rx := maxf(10.0, float(el["rx"]))
	var ry := maxf(10.0, float(el["ry"]))
	var dx := (pos.x - c.x) / rx
	var dy := (pos.y - c.y) / ry
	return (dx * dx + dy * dy) <= 1.0


func _trigger_pat_success(role_id: String, hit_pos: Vector2) -> void:
	if pat_gesture_settled:
		return
	pat_gesture_settled = true
	pat_active = false
	pat_pause_t = 0.45
	var rs := state.get_active_role_state(role_id)
	var pats: Array = DetailContent.get_role(role_id).get("pat_reactions", ["……嗯。"])
	var idx := int(rs.get("pat_idx", 0)) % maxi(1, pats.size())
	var line := String(pats[idx])
	var res := state.settle_interaction(role_id, "pat", pat_op_id)
	pat_op_id = ""
	set_dialog([line], true)
	_spawn_sparkles(hit_pos, 12)
	if bool(res.get("ok", false)):
		if bool(res.get("experience", false)):
			host.set_detail_toast("体验中，不消耗、不保存进度")
		elif int(res.get("aff_delta", 0)) > 0:
			host.set_detail_toast("轻抚完成 · 好感度 +%d" % int(res["aff_delta"]))
			host.sfx("sun")
		else:
			host.set_detail_toast("再摸摸完成（今日首奖已领）")
			host.sfx("click")
	elif String(res.get("msg", "")) != "":
		host.set_detail_toast(String(res["msg"]))


## ---- 4. 一起看风景 ----
func _start_scenic(role_id: String) -> void:
	stop_voice_gallery()
	modal = ""
	pat_active = false
	chat_stage = ""
	host.detail_tab = "interact"
	scenic_active = true
	scenic_phase = 0
	scenic_t = 0.0
	scenic_fade = 1.0 if bool(state.prefs.get("reduce_motion", false)) else 0.0
	scenic_op_id = _next_op_id("view")
	scenic_chosen = {}
	scenic_last_gain = 0
	scenic_last_date = state.effective_date()
	scenic_settled = false
	scenic_intro_text = state.get_scenic_intro(role_id)
	set_dialog([scenic_intro_text], true)


func _scenic_enter_question() -> void:
	scenic_phase = 1
	scenic_t = 0.0
	var sc: Dictionary = DetailContent.get_role(host.profile_sel).get("scenic", {})
	set_dialog([String(sc.get("question", ""))], true)


func _scenic_pick_choice(role_id: String, idx: int) -> void:
	if scenic_phase != 1:
		return
	var sc: Dictionary = DetailContent.get_role(role_id).get("scenic", {})
	var choices: Array = sc.get("choices", [])
	if idx < 0 or idx >= choices.size():
		return
	scenic_chosen = choices[idx]
	scenic_phase = 2
	scenic_t = 0.0
	set_dialog([String(scenic_chosen["reply"])], true)
	_spawn_sparkles(Vector2(500.0, 260.0), 16)


func _scenic_enter_card() -> void:
	var role_id := String(host.profile_sel)
	if scenic_chosen.is_empty():
		var sc: Dictionary = DetailContent.get_role(role_id).get("scenic", {})
		var choices: Array = sc.get("choices", [])
		if not choices.is_empty():
			scenic_chosen = choices[0]
	if not scenic_settled:
		scenic_settled = true
		var res := state.settle_interaction(role_id, "view", scenic_op_id, {
			"ending_id": String(scenic_chosen.get("id", "")),
			"revisit": String(scenic_chosen.get("revisit", "")),
		})
		if bool(res.get("ok", false)):
			scenic_last_gain = int(res.get("aff_delta", 0))
			scenic_last_date = String(res.get("date", state.effective_date()))
			if bool(res.get("experience", false)):
				host.set_detail_toast("体验中，不消耗、不保存进度")
			elif scenic_last_gain > 0:
				host.set_detail_toast("看风景完成 · 好感度 +%d" % scenic_last_gain)
				host.sfx("win")
		elif String(res.get("msg", "")) != "":
			host.set_detail_toast(String(res["msg"]))
	scenic_phase = 3
	scenic_t = 0.0


func _scenic_skip_to_end() -> void:
	if scenic_phase == 0:
		_scenic_enter_question()
		return
	if scenic_phase == 1:
		var sc: Dictionary = DetailContent.get_role(String(host.profile_sel)).get("scenic", {})
		host.set_detail_toast(String(sc.get("choice_hint", "请先做出你的选择")))
		return
	if scenic_phase == 2:
		_dlg_complete_typing()
		_scenic_enter_card()


## ---- 5. 四格奖励点击 ----
func _role_frame_title(role_id: String) -> String:
	var theme: Dictionary = DetailContent.get_role(role_id).get("theme", {})
	return String(theme.get("frame_title", "夜景相框"))


func _reward_tier_title(role_id: String, tier: Dictionary) -> String:
	if String(tier.get("kind", "")) == "frame":
		return _role_frame_title(role_id)
	return String(tier.get("title", ""))


func _reward_tier_desc(role_id: String, tier: Dictionary) -> String:
	if String(tier.get("kind", "")) == "frame":
		return "解锁本角色专属「%s」，可装饰已收集的纪念卡" % _role_frame_title(role_id)
	return String(tier.get("desc", ""))


func _handle_reward_slot_click(role_id: String, idx: int) -> void:
	if idx < 0 or idx >= DetailContent.REWARD_TIERS.size():
		return
	var tier: Dictionary = DetailContent.REWARD_TIERS[idx]
	var rid := String(tier["id"])
	var tier_title := _reward_tier_title(role_id, tier)
	if state.is_reward_claimed(role_id, rid):
		_open_claimed_reward_target(role_id, tier)
		return
	if state.is_experience_mode():
		host.set_detail_toast("体验中，不消耗、不保存进度（可直接试穿/查看）")
		_open_claimed_reward_target(role_id, tier)
		return
	if state.is_reward_eligible(role_id, rid):
		var res := state.claim_rewards(role_id, [rid])
		if bool(res.get("ok", false)):
			host.sfx("win")
			host.set_detail_toast("已领取：%s" % tier_title)
		elif String(res.get("msg", "")) != "":
			host.set_detail_toast(String(res["msg"]))
		return
	var miss := state.reward_missing_pts(role_id, rid)
	host.set_detail_toast("%s · 还差 %d 好感（Lv.%d 解锁）" % [tier_title, miss, int(tier["req_lv"])])


func _open_claimed_reward_target(role_id: String, tier: Dictionary) -> void:
	var kind := String(tier["kind"])
	if kind == "outfit":
		host.detail_tab = "dress"
		dress_preview_id = String(tier["target"])
	elif kind == "frame":
		modal = "giftbox"
		giftbox_tab = "album"
	elif kind == "note":
		modal = "note"


func _album_max_scroll() -> float:
	var role_id := String(host.profile_sel)
	var rs := state.get_active_role_state(role_id)
	var endings: Dictionary = rs.get("scenic_endings", {})
	var rows := int(ceil(float(endings.size()) / 2.0))
	return maxf(0.0, float(rows) * 190.0 - 380.0)


## ---- 统一指针事件处理（最高层弹窗优先，支持按压、拖动、抬起与滚轮）----
func handle_input_event(event: InputEvent) -> bool:
	if not host.detail_open or not is_active_for(String(host.profile_sel)):
		return false
	if host.story_reader_open or host.story_list_open or host.aff_boost_pwd_open or host.boost_dialog_phase != "":
		return false

	# ---- 最高层模态优先拦截（风景 / 纪念卡预览 / 送礼确认 / 短笺）----
	var top_modal := scenic_active or preview_card_ending != "" or modal == "present" or modal == "note"
	if top_modal:
		if event is InputEventMouseButton:
			var mb_top := event as InputEventMouseButton
			if mb_top.button_index == MOUSE_BUTTON_WHEEL_UP or mb_top.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				return true
			if mb_top.button_index != MOUSE_BUTTON_LEFT:
				return false
			if mb_top.double_click:
				return true
			if mb_top.pressed:
				ptr_down = true
				handle_click(host._screen_to_game(mb_top.position))
			else:
				ptr_down = false
				scroll_target = ""
				active_slider = ""
			return true
		if event is InputEventScreenTouch:
			var st_top := event as InputEventScreenTouch
			if st_top.pressed:
				ptr_down = true
				handle_click(host._screen_to_game(st_top.position))
			else:
				ptr_down = false
				scroll_target = ""
				active_slider = ""
			return true
		if event is InputEventScreenDrag or (event is InputEventMouseMotion and ptr_down):
			return true
		return false

	# 滚轮滚动（语音列表 / 纪念册）
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var delta_y := -38.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 38.0
			if modal == "giftbox" and giftbox_tab == "album":
				album_scroll = clampf(album_scroll + delta_y, 0.0, _album_max_scroll())
				return true
			if host.detail_tab == "voice" and modal == "":
				voice_scroll = clampf(voice_scroll + delta_y, 0.0, _voice_max_scroll())
				return true

	# 拖动 / 移动事件
	if event is InputEventScreenDrag or (event is InputEventMouseMotion and ptr_down):
		var raw_pos: Vector2 = event.position
		var gpos: Vector2 = host._screen_to_game(raw_pos)
		if ptr_down:
			if gpos.distance_to(ptr_start) > 10.0:
				ptr_dragged = true
			if active_slider != "":
				_update_slider_at(active_slider, gpos.x)
				return true
			if pat_active and pat_gesture_started and not pat_gesture_settled:
				if _point_in_head(String(host.profile_sel), gpos):
					pat_gesture_hit = true
					_trigger_pat_success(String(host.profile_sel), gpos)
				ptr_last = gpos
				return true
			if scroll_target == "voice":
				var dy := ptr_last.y - gpos.y
				voice_scroll = clampf(voice_scroll + dy, 0.0, _voice_max_scroll())
				ptr_last = gpos
				return true
			if scroll_target == "album":
				var dy2 := ptr_last.y - gpos.y
				album_scroll = clampf(album_scroll + dy2, 0.0, _album_max_scroll())
				ptr_last = gpos
				return true
			ptr_last = gpos
		return pat_active or active_slider != "" or scroll_target != ""

	# 按下 / 抬起事件
	var is_btn := false
	var pressed := false
	var raw_p := Vector2.ZERO
	if event is InputEventMouseButton:
		var mb2 := event as InputEventMouseButton
		if mb2.button_index != MOUSE_BUTTON_LEFT:
			return false
		if mb2.double_click:
			return true
		is_btn = true
		pressed = mb2.pressed
		raw_p = mb2.position
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		is_btn = true
		pressed = st.pressed
		raw_p = st.position
	if not is_btn:
		return false

	var pos: Vector2 = host._screen_to_game(raw_p)
	if pressed:
		ptr_down = true
		ptr_start = pos
		ptr_last = pos
		ptr_dragged = false
		active_slider = ""
		scroll_target = ""
		# 1. 轻抚模式：一次按下至抬起计一次，支持点按或滑过头部区域
		if pat_active:
			pat_gesture_started = true
			pat_gesture_hit = _point_in_head(String(host.profile_sel), pos)
			if pat_gesture_hit:
				_trigger_pat_success(String(host.profile_sel), pos)
			return true
		# 2. 纪念册滚动区（仅在礼盒纪念册页且无预览弹窗时）
		if modal == "giftbox" and giftbox_tab == "album" and preview_card_ending == "":
			if Rect2(160, 152, 680, 396).has_point(pos):
				scroll_target = "album"
				return true
		# 3. 设置页滑条按压
		if modal == "" and not scenic_active and host.detail_tab == "setting":
			var sl := _hit_setting_slider(pos)
			if sl != "":
				active_slider = sl
				_update_slider_at(sl, pos.x)
				return true
		# 4. 语音列表拖动区
		if modal == "" and not scenic_active and host.detail_tab == "voice":
			if Rect2(218, 204, 746, 282).has_point(pos):
				scroll_target = "voice"
				return true
		# 其余点击立刻响应（保持原点击手感，且子面板屏蔽底层）
		handle_click(pos)
		return true
	else:
		# 抬起事件
		var was_dragged := ptr_dragged
		var was_pat := pat_active and pat_gesture_started
		var was_slider := active_slider
		var was_scroll := scroll_target
		ptr_down = false
		ptr_dragged = false
		active_slider = ""
		scroll_target = ""
		if was_slider != "":
			state.commit_atomic()
			return true
		if was_pat:
			pat_gesture_started = false
			if not pat_gesture_hit and not pat_gesture_settled and not was_dragged:
				# 轻点空白取消轻抚
				pat_active = false
				host.set_detail_toast("已取消轻抚")
			return true
		if was_scroll == "voice":
			if not was_dragged:
				_handle_voice_list_click(pos)
			return true
		if was_scroll == "album":
			if not was_dragged:
				_handle_album_list_click(pos)
			return true
		return true


## 公开点击入口（兼容 handle_detail_click 及自动化真实点按测试）
func handle_click(pos: Vector2) -> void:
	var role_id := String(host.profile_sel)
	if not is_active_for(role_id):
		return

	# 1. 全屏风景模式（屏蔽底层一切热区）
	if scenic_active:
		_handle_scenic_click(role_id, pos)
		return

	# 2. 弹窗层（严格屏蔽底层热区）
	if preview_card_ending != "":
		_handle_card_preview_click(pos)
		return
	if modal == "present":
		_handle_present_modal_click(role_id, pos)
		return
	if modal == "giftbox":
		_handle_giftbox_modal_click(role_id, pos)
		return
	if modal == "note":
		_handle_note_modal_click(role_id, pos)
		return

	# 3. 轻抚模式（若通过 handle_click 直接调用）
	if pat_active:
		if _point_in_head(role_id, pos):
			_trigger_pat_success(role_id, pos)
		else:
			pat_active = false
			host.set_detail_toast("已取消轻抚")
		return

	# 4. 右上关闭按钮与礼盒按钮（非弹窗时始终可用）
	if host.detail_close_rect().has_point(pos):
		host.close_detail()
		return
	if host._rect_of(host.DETAIL_LAYOUT["gift"] as Array).has_point(pos):
		handle_action("gift")
		return
	if host._rect_of(host.DETAIL_LAYOUT["back"] as Array).has_point(pos):
		handle_action("back")
		return

	# 5. 左侧 5 页签
	var tabs: Dictionary = host.DETAIL_LAYOUT["tabs"]
	for tk in host.DETAIL_TABS:
		if host._rect_of(tabs[tk] as Array).has_point(pos):
			handle_action(String(tk))
			return

	# 6. 子页签内容面板（屏蔽底层互动区与剧情卡）
	if host.detail_tab == "voice":
		_handle_voice_panel_click(role_id, pos)
		return
	if host.detail_tab == "dress":
		_handle_dress_panel_click(role_id, pos)
		return
	if host.detail_tab == "setting":
		_handle_setting_panel_click(role_id, pos)
		return

	# 7. 互动主页面：聊天选项优先于底层
	if chat_stage == "choosing":
		var opt_rects := _chat_option_rects()
		for oi in opt_rects.size():
			if (opt_rects[oi] as Rect2).has_point(pos):
				_select_chat_option(role_id, oi)
				return
		if _chat_cancel_rect().has_point(pos):
			chat_stage = ""
			chat_topic = {}
			chat_op_id = ""
			set_dialog(_default_greeting_lines(role_id), false)
			host.set_detail_toast("已结束本次聊天")
			return

	# 对话框与下一句
	var dlg_r: Rect2 = host._rect_of(host.DETAIL_LAYOUT["dialog"] as Array)
	var next_r: Rect2 = host._rect_of(host.DETAIL_LAYOUT["dialog_next"] as Array)
	if next_r.has_point(pos) or dlg_r.has_point(pos):
		_advance_dialog(role_id)
		return

	# 四格奖励
	var rewards: Array = host.DETAIL_LAYOUT["rewards"]
	for ri in rewards.size():
		if host._rect_of(rewards[ri] as Array).has_point(pos):
			handle_action("reward_%d" % ri)
			return

	# 四个互动按钮
	var inter_rects: Array = host.DETAIL_LAYOUT["interactions"]
	for ii in mini(DetailContent.INTERACTION_META.size(), inter_rects.size()):
		if host._rect_of(inter_rects[ii] as Array).has_point(pos):
			handle_action(String(DetailContent.INTERACTION_META[ii]["id"]))
			return

	# 两张剧情卡
	var cards: Array = host.DETAIL_LAYOUT["storycards"]
	for ci in cards.size():
		if host._rect_of(cards[ci] as Array).has_point(pos):
			stop_voice_gallery()
			host.detail_action("storycard_%d" % ci)
			return


## ---- 各子面板点击实现 ----
func _handle_scenic_click(role_id: String, pos: Vector2) -> void:
	# 左上返回（中途返回不扣次数）
	if Rect2(20, 20, 96, 36).has_point(pos):
		scenic_active = false
		scenic_fade = 0.0
		return
	# 右上直接看结尾（纪念卡界面时为完成）
	if scenic_phase < 3 and Rect2(842, 20, 138, 36).has_point(pos):
		_scenic_skip_to_end()
		return
	if scenic_phase == 0:
		if _dlg_is_typing():
			_dlg_complete_typing()
		else:
			_scenic_enter_question()
		return
	if scenic_phase == 1:
		var crects := _scenic_choice_rects()
		for ci in crects.size():
			if (crects[ci] as Rect2).has_point(pos):
				_scenic_pick_choice(role_id, ci)
				return
		if _dlg_is_typing():
			_dlg_complete_typing()
		return
	if scenic_phase == 2:
		if _dlg_is_typing():
			_dlg_complete_typing()
		else:
			_scenic_enter_card()
		return
	if scenic_phase == 3:
		# 收下纪念卡按钮或点卡外返回
		if Rect2(410, 502, 180, 42).has_point(pos):
			scenic_active = false
			scenic_fade = 0.0
			set_dialog([String(scenic_chosen.get("reply", ""))], true)
			return


func _handle_present_modal_click(role_id: String, pos: Vector2) -> void:
	var box := Rect2(230, 108, 540, 424)
	if not box.has_point(pos) or Rect2(726, 120, 32, 32).has_point(pos):
		modal = ""
		return
	# 通用礼物卡
	if Rect2(256, 206, 232, 126).has_point(pos):
		gift_selected = String(DetailContent.UNIVERSAL_GIFT["id"])
		host.sfx("click")
		return
	# 专属礼物卡
	var ex_gift: Dictionary = DetailContent.get_role(role_id).get("exclusive_gift", {})
	if Rect2(512, 206, 232, 126).has_point(pos):
		var ex_id := String(ex_gift.get("id", ""))
		if ex_id != "":
			gift_selected = ex_id
		host.sfx("click")
		return
	# 取消
	if Rect2(316, 468, 156, 42).has_point(pos):
		modal = ""
		return
	# 确认送出
	if Rect2(528, 468, 156, 42).has_point(pos):
		_confirm_send_gift(role_id)
		return


func _handle_giftbox_modal_click(role_id: String, pos: Vector2) -> void:
	var box := Rect2(130, 68, 740, 512)
	if not box.has_point(pos) or Rect2(800, 82, 54, 30).has_point(pos):
		modal = ""
		return
	# 顶部分页：好感奖励 / 纪念册
	if Rect2(154, 82, 126, 34).has_point(pos):
		giftbox_tab = "rewards"
		return
	if Rect2(290, 82, 126, 34).has_point(pos):
		giftbox_tab = "album"
		return
	if giftbox_tab == "rewards":
		# 一键领取
		if Rect2(656, 82, 126, 34).has_point(pos):
			var res := state.claim_all_rewards(role_id)
			if bool(res.get("ok", false)):
				host.sfx("win")
				host.set_detail_toast("一键领取成功（共 %d 项）" % (res["claimed"] as Array).size())
			elif String(res.get("msg", "")) != "":
				host.set_detail_toast(String(res["msg"]))
			else:
				host.set_detail_toast("当前没有可领取的奖励")
			return
		# 4 档单领/查看按钮
		for i in DetailContent.REWARD_TIERS.size():
			var row_y := 142.0 + float(i) * 102.0
			var btn_r := Rect2(724, row_y + 26.0, 114, 38)
			if btn_r.has_point(pos):
				_handle_reward_slot_click(role_id, i)
				return
	else:
		# 相框开关按钮
		var frame_title := _role_frame_title(role_id)
		if Rect2(596, 82, 186, 34).has_point(pos):
			if not state.is_frame_unlocked(role_id):
				host.set_detail_toast("好感 Lv.6（1100点）奖励解锁%s" % frame_title)
			else:
				var tr := state.toggle_frame(role_id)
				if bool(tr.get("ok", false)):
					host.set_detail_toast("%s已%s" % [frame_title, "开启" if bool(tr.get("enabled", false)) else "关闭"])
			return
		_handle_album_list_click(pos)


func _handle_album_list_click(pos: Vector2) -> void:
	var role_id := String(host.profile_sel)
	var rs := state.get_active_role_state(role_id)
	var endings: Dictionary = rs.get("scenic_endings", {})
	if endings.is_empty():
		# 空状态「一起看风景」按钮
		if Rect2(410, 358, 180, 42).has_point(pos):
			modal = ""
			_start_scenic(role_id)
		return
	var sc: Dictionary = DetailContent.get_role(role_id).get("scenic", {})
	var choices: Array = sc.get("choices", [])
	var shown_idx := 0
	for c in choices:
		var eid := String(c["id"])
		if not endings.has(eid):
			continue
		var col := shown_idx % 2
		var row := int(float(shown_idx) / 2.0)
		var cr := Rect2(166.0 + float(col) * 340.0, 160.0 + float(row) * 190.0 - album_scroll, 318.0, 170.0)
		if cr.has_point(pos):
			preview_card_ending = eid
			return
		shown_idx += 1


func _handle_card_preview_click(pos: Vector2) -> void:
	var box := Rect2(220, 118, 560, 404)
	if not box.has_point(pos) or Rect2(420, 466, 160, 40).has_point(pos):
		preview_card_ending = ""


func _handle_note_modal_click(role_id: String, pos: Vector2) -> void:
	var box := Rect2(220, 130, 560, 380)
	if not box.has_point(pos) or Rect2(544, 448, 146, 40).has_point(pos):
		modal = ""
		return
	if Rect2(308, 448, 210, 40).has_point(pos):
		var tr := state.toggle_greet_enabled(role_id)
		if bool(tr.get("ok", false)):
			host.set_detail_toast("主页专属问候已%s" % ("开启" if bool(tr.get("enabled", true)) else "关闭"))
		else:
			host.set_detail_toast("领取 Lv.9 奖励后可切换")


func _handle_voice_panel_click(role_id: String, pos: Vector2) -> void:
	# 全部 / 收藏
	if Rect2(218, 132, 74, 28).has_point(pos):
		voice_filter_mode = "all"
		voice_scroll = 0.0
		return
	if Rect2(298, 132, 74, 28).has_point(pos):
		voice_filter_mode = "fav"
		voice_scroll = 0.0
		return
	# 章节筛选：全, 1..9
	for idx in 10:
		var bx := 218.0 + float(idx) * 74.0
		if Rect2(bx, 168, 68, 26).has_point(pos):
			voice_filter_ch = idx
			voice_scroll = 0.0
			return
	# 底部播放控制栏
	if Rect2(646, 548, 52, 34).has_point(pos):
		if voice_playing_key != "":
			_voice_play_next_in_list(voice_playing_key, voice_play_gen, -1)
		return
	if Rect2(706, 548, 66, 34).has_point(pos):
		stop_voice_gallery()
		return
	if Rect2(780, 548, 52, 34).has_point(pos):
		if voice_playing_key != "":
			_voice_play_next_in_list(voice_playing_key, voice_play_gen, 1)
		return
	if Rect2(842, 548, 120, 34).has_point(pos):
		voice_autoplay = not voice_autoplay
		host.set_detail_toast("语音连播已%s" % ("开启（列表末尾停止）" if voice_autoplay else "关闭（单句播放）"))
		return
	# 列表区点击
	if Rect2(218, 204, 746, 282).has_point(pos):
		_handle_voice_list_click(pos)


func _handle_voice_list_click(pos: Vector2) -> void:
	var role_id := String(host.profile_sel)
	var list := _filtered_voice_items(role_id)
	var list_rect := Rect2(218, 204, 746, 282)
	if not list_rect.has_point(pos):
		return
	var row_h := 46.0
	var local_y := pos.y - list_rect.position.y + voice_scroll
	var idx := int(floor(local_y / row_h))
	if idx < 0 or idx >= list.size():
		return
	var item: Dictionary = list[idx]
	var ch := int(item["chapter"])
	var k := String(item["key"])
	if not state.is_chapter_unlocked_for_role(role_id, ch):
		host.set_detail_toast("第%d章语音尚未解锁（%s）" % [ch, state.chapter_unlock_hint(role_id, ch)])
		return
	# 收藏按钮热区（最右侧）
	if pos.x >= 910.0:
		var fr := state.toggle_voice_fav(role_id, k)
		if bool(fr.get("ok", false)):
			host.set_detail_toast("已%s收藏" % ("加入" if bool(fr.get("fav", false)) else "取消"))
		return
	# 点击播放 / 若当前正在播则重播或停止
	if voice_playing_key == k and host.voice_player != null and host.voice_player.playing:
		stop_voice_gallery()
	else:
		play_voice_entry(role_id, item, true)


func _voice_max_scroll() -> float:
	var list := _filtered_voice_items(host.profile_sel)
	return maxf(0.0, float(list.size()) * 46.0 - 282.0)


func _handle_dress_panel_click(role_id: String, pos: Vector2) -> void:
	var outfits: Array = DetailContent.get_role(role_id).get("outfits", [])
	for i in outfits.size():
		var o: Dictionary = outfits[i]
		var cr := Rect2(704, 166.0 + float(i) * 114.0, 266, 102)
		if cr.has_point(pos):
			dress_preview_id = String(o["id"])
			host.sfx("click")
			return
	# 确认穿戴 / 解锁提示
	if Rect2(704, 520, 152, 40).has_point(pos):
		var target := dress_preview_id if dress_preview_id != "" else state.get_equipped_outfit(role_id)
		if not state.is_outfit_unlocked(role_id, target):
			var o2 := DetailContent.get_outfit(role_id, target)
			var req_r := String(o2.get("unlock_reward", ""))
			if req_r != "" and state.is_reward_eligible(role_id, req_r):
				modal = "giftbox"
				giftbox_tab = "rewards"
				host.set_detail_toast("已达成条件，可在奖励页领取该外观")
			else:
				host.set_detail_toast(String(o2.get("unlock_hint", "尚未解锁")))
			return
		var res := state.equip_outfit(role_id, target)
		if bool(res.get("ok", false)):
			host.sfx("sun")
			if bool(res.get("experience", false)):
				host.set_detail_toast("体验中试穿（不保存进度）")
			else:
				host.set_detail_toast("已穿戴：%s" % String(DetailContent.get_outfit(role_id, target).get("name", "")))
		elif String(res.get("msg", "")) != "":
			host.set_detail_toast(String(res["msg"]))
		return
	# 恢复默认
	if Rect2(866, 520, 104, 40).has_point(pos):
		dress_preview_id = "default"
		var res2 := state.equip_outfit(role_id, "default")
		if bool(res2.get("ok", false)):
			host.sfx("click")
			host.set_detail_toast("已恢复默认原画")
		return


func _hit_setting_slider(pos: Vector2) -> String:
	var rows := [["vol_bgm", 192.0], ["vol_sfx", 236.0], ["vol_voice", 280.0]]
	for row in rows:
		var r := Rect2(390.0, float(row[1]) - 10.0, 340.0, 28.0)
		if r.has_point(pos):
			return String(row[0])
	return ""


func _update_slider_at(pref_key: String, gx: float) -> void:
	var ratio := clampf((gx - 396.0) / 328.0, 0.0, 1.0)
	state.set_pref(pref_key, snappedf(ratio, 0.05), false)
	if pref_key == "vol_voice" and ratio <= 0.001:
		stop_voice_gallery()


func _handle_setting_panel_click(role_id: String, pos: Vector2) -> void:
	# 静音开关（三路独立）
	var mutes := [["mute_bgm", 192.0], ["mute_sfx", 236.0], ["mute_voice", 280.0]]
	for mr in mutes:
		var r := Rect2(820.0, float(mr[1]) - 11.0, 126.0, 28.0)
		if r.has_point(pos):
			var mk := String(mr[0])
			var nxt := not bool(state.prefs.get(mk, false))
			state.set_pref(mk, nxt, true)
			if mk == "mute_voice" and nxt:
				stop_voice_gallery()
			return
	# 滑条点击
	var sl := _hit_setting_slider(pos)
	if sl != "":
		_update_slider_at(sl, pos.x)
		state.commit_atomic()
		return
	# 打字速度 4 档
	var speeds := ["slow", "normal", "fast", "instant"]
	for si in speeds.size():
		var sr := Rect2(390.0 + float(si) * 116.0, 338.0, 104.0, 32.0)
		if sr.has_point(pos):
			state.set_pref("typing_speed", speeds[si], true)
			host.sfx("click")
			return
	# 操作开关 3 项
	var toggles := [
		["reduce_motion", Rect2(236, 404, 218, 36)],
		["pat_direct", Rect2(474, 404, 228, 36)],
		["scenic_auto", Rect2(722, 404, 224, 36)],
	]
	for tg in toggles:
		if (tg[1] as Rect2).has_point(pos):
			var tk := String(tg[0])
			state.set_pref(tk, not bool(state.prefs.get(tk, false)), true)
			host.sfx("click")
			return
	# 当前角色专属问候开关
	if Rect2(236, 468, 320, 36).has_point(pos):
		var tr := state.toggle_greet_enabled(role_id)
		if bool(tr.get("ok", false)):
			var rname2 := String(DetailContent.get_role(role_id).get("name", role_id))
			host.set_detail_toast("已%s %s 专属主页问候" % ["开启" if bool(tr.get("enabled", true)) else "关闭", rname2])
		else:
			host.set_detail_toast("领取 Lv.9 奖励后可开关专属问候")
		return
	# 恢复默认偏好（不清除好感/奖励/服装/回忆）
	if Rect2(760, 536, 186, 38).has_point(pos):
		state.reset_prefs_to_default()
		host.sfx("click")
		host.set_detail_toast("已恢复默认偏好设置（好感与收集均保留）")
		return


## ---- 贴图与构图 ----
func _load_tex_cached(path: String) -> Texture2D:
	if path == "":
		return null
	if outfit_tex_cache.has(path):
		return outfit_tex_cache[path]
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	if outfit_tex_cache.size()>=6: outfit_tex_cache.erase(outfit_tex_cache.keys()[0])
	outfit_tex_cache[path] = t
	return t


func _compute_outfit_rect(role_id: String, outfit_id: String) -> Rect2:
	var o := DetailContent.get_outfit(role_id, outfit_id)
	if String(o.get("mode", "bg")) == "bg":
		return Rect2(0, 0, W, H)
	var t := _load_tex_cached(String(o.get("path", "")))
	if t == null or t.get_height() <= 0:
		return Rect2(280, 60, 300, 520)
	var th := float(o.get("height", 540.0))
	var tw := th * (float(t.get_width()) / float(t.get_height()))
	var cx := float(o.get("cx", 430.0))
	if scenic_active:
		cx = W * 0.5
	var foot_y := float(o.get("foot_y", 612.0))
	return Rect2(cx - tw * 0.5, foot_y - th, tw, th)


func _draw_clean_backdrop(role_id: String) -> void:
	var theme: Dictionary = DetailContent.get_role(role_id).get("theme", {})
	var style := String(theme.get("backdrop_style", "moon_window"))
	var c_top: Color = theme.get("bg_top", Color(0.08, 0.06, 0.19))
	var c_mid: Color = theme.get("bg_mid", Color(0.14, 0.10, 0.30))
	var c_bot: Color = theme.get("bg_bot", Color(0.07, 0.05, 0.15))
	var glow: Color = theme.get("glow", Color(0.7, 0.56, 1.0, 0.25))
	host.draw_vgrad_rrect(Rect2(0, 0, W, H * 0.62), 0.0, c_top, c_mid)
	host.draw_vgrad_rrect(Rect2(0, H * 0.58, W, H * 0.42), 0.0, c_mid, c_bot)
	if style == "sunny_meadow":
		# 晴空阳光与柔光泡泡（不含战斗草坪操作栏）
		host.draw_circle(Vector2(690, 128), 168.0, Color(1.0, 0.92, 0.68, 0.12))
		host.draw_circle(Vector2(690, 128), 90.0, Color(1.0, 0.94, 0.76, 0.20))
		host.draw_circle(Vector2(690, 128), 38.0, Color(1.0, 0.96, 0.84, 0.80))
		var bubbles := [
			[Vector2(250, 160), 26.0], [Vector2(310, 290), 18.0], [Vector2(620, 250), 30.0],
			[Vector2(760, 340), 22.0], [Vector2(210, 410), 20.0], [Vector2(570, 140), 16.0],
		]
		for b in bubbles:
			host.draw_circle(b[0], float(b[1]), Color(0.70, 0.90, 1.0, 0.12))
			host.draw_arc(b[0], float(b[1]), 0.0, TAU, 24, Color(0.84, 0.96, 1.0, 0.36), 1.5)
		host.draw_rect(Rect2(0, 558, W, 82), Color(0.06, 0.18, 0.20, 0.68))
		host.draw_line(Vector2(0, 558), Vector2(W, 558), Color(0.65, 0.94, 0.86, 0.32), 2.0)
	elif style == "warm_lamp" or style == "hearth_glow":
		# 暖灯 / 烤炉余温柔光
		host.draw_circle(Vector2(650, 180), 175.0, Color(glow.r, glow.g, glow.b, 0.14))
		host.draw_circle(Vector2(650, 180), 86.0, Color(1.0, 0.84, 0.56, 0.22))
		host.draw_rrect_stroke(Rect2(240, 56, 520, 420), 24.0, Color(glow.r, glow.g, glow.b, 0.24), 2.0)
		host.draw_rect(Rect2(0, 560, W, 80), Color(0.08, 0.06, 0.10, 0.72))
		host.draw_line(Vector2(0, 560), Vector2(W, 560), Color(1.0, 0.80, 0.55, 0.30), 2.0)
	elif style == "cloud_roof" or style == "breeze_bench" or style == "rain_post" or style == "fork_road":
		# 开阔天空 / 长椅微风 / 雨后微光 / 岔路远景
		host.draw_circle(Vector2(660, 150), 156.0, Color(glow.r, glow.g, glow.b, 0.12))
		host.draw_circle(Vector2(660, 150), 78.0, Color(glow.r, glow.g, glow.b, 0.18))
		var clouds := [Vector2(290, 140), Vector2(560, 115), Vector2(740, 175)]
		for cp in clouds:
			host.draw_circle(cp, 34.0, Color(1, 1, 1, 0.08))
			host.draw_circle(cp + Vector2(28, 6), 26.0, Color(1, 1, 1, 0.07))
			host.draw_circle(cp - Vector2(26, -6), 24.0, Color(1, 1, 1, 0.07))
		host.draw_rrect_stroke(Rect2(230, 52, 540, 420), 28.0, Color(glow.r, glow.g, glow.b, 0.20), 2.0)
		host.draw_rect(Rect2(0, 560, W, 80), Color(0.05, 0.06, 0.13, 0.72))
		host.draw_line(Vector2(0, 560), Vector2(W, 560), Color(glow.r, glow.g, glow.b, 0.30), 2.0)
	else:
		# 月光观星窗框（无角色残留）
		host.draw_circle(Vector2(660, 148), 156.0, Color(glow.r, glow.g, glow.b, 0.10))
		host.draw_circle(Vector2(660, 148), 96.0, Color(glow.r, glow.g, glow.b, 0.16))
		host.draw_circle(Vector2(660, 140), 42.0, Color(0.95, 0.93, 1.0, 0.85))
		host.draw_circle(Vector2(676, 130), 36.0, c_mid)
		var win_col := Color(0.55, 0.50, 0.82, 0.22)
		host.draw_rrect_stroke(Rect2(250, 44, 500, 420), 140.0, win_col, 2.5)
		host.draw_line(Vector2(500, 44), Vector2(500, 464), win_col, 1.5)
		host.draw_line(Vector2(250, 260), Vector2(750, 260), win_col, 1.5)
		host.draw_rect(Rect2(0, 560, W, 80), Color(0.05, 0.04, 0.12, 0.72))
		host.draw_line(Vector2(0, 560), Vector2(W, 560), Color(0.76, 0.68, 1.0, 0.28), 2.0)
		var star_pts := [
			Vector2(290, 110), Vector2(340, 82), Vector2(420, 130), Vector2(580, 96),
			Vector2(720, 180), Vector2(770, 110), Vector2(220, 180), Vector2(840, 150),
		]
		for sp in star_pts:
			host.draw_circle(sp, 2.0, Color(0.95, 0.92, 1.0, 0.55))


## ---- 主渲染入口 ----
func draw() -> void:
	var role_id := String(host.profile_sel)
	if not is_active_for(role_id):
		return
	if active_role != role_id:
		on_open_detail(role_id)

	# 1. 舞台底图 + 单个人物合成（大肥鱼原画含旧面板，看风景自动切干净底图+默认立绘）
	var oid := _effective_stage_outfit_id(role_id)
	var o := DetailContent.get_outfit(role_id, oid)
	var baked_ui := bool(o.get("has_baked_ui", false))
	stage_sprite_rect = _compute_outfit_rect(role_id, oid)
	if baked_ui and host.detail_tab!="interact":
		host.harbor.portrait(role_id,"default")
		last_art=null
		fade_art=null
	elif String(o.get("mode", "bg")) == "bg":
		var bg := _load_tex_cached(String(o.get("path", "")))
		if bg != null:
			host.draw_texture_rect(bg, Rect2(0, 0, W, H), false)
			if bg!=last_art:
				fade_art=last_art if host.detail_tab=="dress" and not baked_ui and host.harbor.motion() else null
				last_art=bg
				fade_age=0.0
			if fade_art!=null and fade_age<.28:
				host.draw_texture_rect(fade_art,Rect2(0,0,W,H),false,Color(1,1,1,1.0-fade_age/.28))
		else:
			_draw_clean_backdrop(role_id)
		# 若当前原画自带旧界面且正处于非 interact 页签（语音/换装/设置），用柔和全屏暗纱统一收束旧界面，避免局部黑框从面板边缘穿帮
		if baked_ui and not scenic_active and host.detail_tab != "interact":
			host.draw_rect(Rect2(0, 0, W, H), Color(0.035, 0.032, 0.088, 0.62))
	else:
		_draw_clean_backdrop(role_id)
		var sp_tex := _load_tex_cached(String(o.get("path", "")))
		if sp_tex != null:
			var tint := Color(1.0, 1.0, 1.0, 1.0)
			if pat_pause_t > 0.0:
				tint = Color(1.03, 0.99, 1.05, 1.0)
			host.draw_texture_rect(sp_tex, stage_sprite_rect, false, tint)
		else:
			# 缺失兜底：回退原画并提示
			var fb := _load_tex_cached(String(host.detail_data().get("bg", "")))
			if fb != null:
				host.draw_texture_rect(fb, Rect2(0, 0, W, H), false)

	if host.detail_tab in ["interact","dress"] and not pat_active and not scenic_active:
		host.harbor.lights()
	# 2. 轻量光点特效
	for sp in sparkles:
		var a := 1.0 - clampf(float(sp["t"]) / maxf(0.01, float(sp["max"])), 0.0, 1.0)
		var col: Color = sp["col"]
		host.draw_circle(sp["pos"], float(sp["r"]) * (0.7 + 0.5 * a), Color(col.r, col.g, col.b, a * 0.9))

	# 3. 全屏看风景模式（收起两侧面板）
	if scenic_active:
		_draw_scenic_mode(role_id)
		_draw_toast()
		return

	# 4. 顶部栏（返回 + 标题 + 体验模式横幅 + 右上好感卡/关闭/礼盒）
	_draw_top_chrome(role_id)

	# 5. 左侧 5 页签
	_draw_left_tabs()

	# 6. 主区内容按页签绘制
	if host.detail_tab == "interact":
		_draw_interact_right_panel(role_id)
		_draw_dialog_box(role_id)
		if chat_stage == "choosing":
			_draw_chat_options()
		if pat_active:
			_draw_pat_guide(role_id)
	elif host.detail_tab == "voice":
		_draw_voice_panel(role_id)
	elif host.detail_tab == "dress":
		_draw_dress_panel(role_id)
	elif host.detail_tab == "setting":
		_draw_setting_panel(role_id)

	# 7. 原剧情列表（角色故事页签）
	if host.story_list_open:
		host.draw_story_list()

	# 8. 顶层弹窗（礼盒/纪念册、送礼确认、短笺、纪念卡预览）
	if modal == "present":
		_draw_present_modal(role_id)
	elif modal == "giftbox":
		_draw_giftbox_modal(role_id)
	elif modal == "note":
		_draw_note_modal(role_id)
	if preview_card_ending != "":
		_draw_card_preview_modal(role_id, preview_card_ending)

	# 9. Toast 提示条
	_draw_toast()


func _draw_top_chrome(role_id: String) -> void:
	var oid_c := _effective_stage_outfit_id(role_id)
	var baked_c := bool(DetailContent.get_outfit(role_id, oid_c).get("has_baked_ui", false))
	if not baked_c or host.detail_tab!="interact":
		var back: Rect2 = host._rect_of(host.DETAIL_LAYOUT["back"] as Array)
		host.rrect(back, Color(0.10, 0.08, 0.20, 0.84), 12)
		host.rrect_border(back, Color(0.55, 0.62, 0.88, 0.35), 1, 12)
		host.dtext("‹", back.position + Vector2(0, 5), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, back.size.x)
		host.dtext("角色详情", Vector2(back.end.x + 12, back.position.y + 12), 19, Color.WHITE)
	host.dtext("‹ 返回", Vector2(12, 88), 11, Color(0.82, 0.87, 1.0, 0.85))

	# 满级彩蛋「体验模式」横幅
	if state.is_experience_mode():
		var br := Rect2(246, 14, 420, 32)
		host.rrect(br, Color(0.32, 0.14, 0.36, 0.92), 10)
		host.rrect_border(br, Color("ff9ec4"), 1, 10)
		host.dtext("体验中，不消耗、不保存进度（满级彩蛋）", Vector2(br.position.x, br.position.y + 8.0),
				13, Color("ffe3f0"), HORIZONTAL_ALIGNMENT_CENTER, br.size.x)

	# 右上好感度卡
	var pr: Dictionary = host.detail_aff_progress()
	var card := Rect2(700.0, 12.0, 292.0, 102.0)
	var ctex: ImageTexture = host.detail_card_texture()
	if ctex != null:
		host.draw_texture_rect(ctex, card, false)
	else:
		host.rrect(card, Color(0.094, 0.078, 0.173, 0.985), 16)
	host.rrect_border(card, Color(1.0, 0.55, 0.75, 0.55), 1, 16)
	host.dtext("♥", Vector2(716.0, 24.0), 20, Color("ff5f8f"))
	host.dtext("好感度 Lv.%d" % int(pr["lv"]), Vector2(744.0, 26.0), 17, Color.WHITE)

	# 关闭按钮（在礼盒左侧）
	var cr: Rect2 = host.detail_close_rect()
	host.rrect(cr, Color(0.200, 0.239, 0.439, 0.92), 9)
	host.rrect_border(cr, Color(0.627, 0.745, 1.0, 0.55), 1, 9)
	host.dtext("关闭", Vector2(cr.position.x, cr.position.y + 8.0), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x)

	# 顶部礼盒按钮 + 未领小红点
	var gr: Rect2 = host._rect_of(host.DETAIL_LAYOUT["gift"] as Array)
	host.rrect(gr, Color(1.0, 0.62, 0.77, 0.24), 9)
	host.rrect_border(gr, Color(1.0, 0.72, 0.85, 0.45), 1, 9)
	var gcx := gr.position.x + gr.size.x * 0.5
	var gcy := gr.position.y + gr.size.y * 0.5
	host.draw_rect(Rect2(gcx - 8.0, gcy - 3.0, 16.0, 11.0), Color("ffd166"))
	host.draw_rect(Rect2(gcx - 10.0, gcy - 7.0, 20.0, 5.0), Color("ffb3c4"))
	host.draw_rect(Rect2(gcx - 1.5, gcy - 7.0, 3.0, 15.0), Color("ff8fb0"))
	if state.has_unclaimed_rewards(role_id):
		host.draw_circle(Vector2(gr.end.x - 4.0, gr.position.y + 4.0), 5.0, Color("ff3b6b"))
		host.draw_circle(Vector2(gr.end.x - 4.0, gr.position.y + 4.0), 2.2, Color.WHITE)

	# 进度条与数值（3000..3999 显示「Lv.9 · 距第九章还差 N」）
	var pts := int(pr["pts"])
	var nxt := int(pr["next"])
	var pct := float(pr["pct"])
	var val_txt := ""
	if nxt >= 0:
		val_txt = "%d / %d" % [pts, nxt]
	elif pts < 4000:
		pct = clampf(float(pts - 3000) / 1000.0, 0.0, 1.0)
		val_txt = "Lv.9 · 距第九章还差 %d" % (4000 - pts)
	else:
		pct = 1.0
		val_txt = "◆   羁绊满级   ·   "+String(host.affection_badge_title(role_id))
	var pb := Rect2(718.0, 62.0, 256.0, 10.0)
	host.rrect(pb, Color(1, 1, 1, 0.16), 5)
	var pb_w := maxf(6.0, 256.0 * pct)
	host.draw_grad_rrect(Rect2(718.0, 62.0, pb_w, 10.0), 5.0, Color("ff5f8f"), Color("ff9ec4"))
	host.dtext(val_txt, Vector2(718.0, 82.0), 12, Color(0.94, 0.96, 1.0, 0.94), HORIZONTAL_ALIGNMENT_RIGHT, 256.0)


func _draw_left_tabs() -> void:
	host.rrect(Rect2(2, 104, 190, 266), Color(0.071, 0.078, 0.176, 0.86), 14)
	host.rrect_border(Rect2(2, 104, 190, 266), Color(0.45, 0.52, 0.78, 0.30), 1, 14)
	var tab_labels := ["好感互动", "角色故事", "语音鉴赏", "换装", "设置"]
	var tab_icons := ["♥", "✦", "♪", "✿", "⚙"]
	for ti in host.DETAIL_TABS.size():
		var tid: String = host.DETAIL_TABS[ti]
		var tr2: Rect2 = host._rect_of(host.DETAIL_LAYOUT["tabs"][tid] as Array)
		var is_sel: bool = (host.detail_tab == tid)
		host.rrect(tr2, Color(1.0, 0.47, 0.67, 0.36) if is_sel else Color(0.071, 0.078, 0.176, 0.88), 10)
		host.rrect_border(tr2, Color(1, 1, 1, 0.52) if is_sel else Color(0.45, 0.52, 0.78, 0.35), 1, 10)
		host.dtext(String(tab_icons[ti]), Vector2(tr2.position.x + 16.0, tr2.position.y + tr2.size.y * 0.5 - 10.0),
				16, Color("ffd6e8") if is_sel else Color(0.86, 0.90, 1.0))
		host.dtext(String(tab_labels[ti]), Vector2(tr2.position.x + 44.0, tr2.position.y + tr2.size.y * 0.5 - 9.0),
				14, Color.WHITE if is_sel else Color(0.93, 0.95, 1.0))


func _draw_interact_right_panel(role_id: String) -> void:
	var oid := _effective_stage_outfit_id(role_id)
	var baked := bool(DetailContent.get_outfit(role_id, oid).get("has_baked_ui", false))
	var panel_a := 0.99 if baked else 0.82
	if baked:
		# 连贯盖住旧大肥鱼背景右侧烘焙区域，不漏出间隙文字
		host.rrect(Rect2(698, 114, 298, 470), Color(0.071, 0.078, 0.176, 0.99), 14)
	host.rrect(Rect2(700, 118, 292, 118), Color(0.071, 0.078, 0.176, panel_a), 12)
	host.rrect(Rect2(700, 240, 292, 180), Color(0.071, 0.078, 0.176, panel_a), 12)
	host.rrect(Rect2(700, 424, 292, 156), Color(0.071, 0.078, 0.176, panel_a), 12)
	host.dtext("好感度奖励", Vector2(715, 124), 12, Color("ede2ff"))
	host.dtext("互动选项", Vector2(715, 244), 12, Color("ede2ff"))
	host.dtext("代币: %d" % int(host.affection["tokens"]), Vector2(852, 244), 11, Color("ffd678"), HORIZONTAL_ALIGNMENT_RIGHT, 126.0)
	host.dtext("角色剧情", Vector2(715, 430), 12, Color("ede2ff"))

	# 四格奖励（还差 N / 领取 / 已领）
	var rew_rects: Array = host.DETAIL_LAYOUT["rewards"]
	for rj in mini(DetailContent.REWARD_TIERS.size(), rew_rects.size()):
		var tier: Dictionary = DetailContent.REWARD_TIERS[rj]
		var rid := String(tier["id"])
		var rr: Rect2 = host._rect_of(rew_rects[rj] as Array)
		var col := Color(String(tier["color"]))
		var claimed := state.is_reward_claimed(role_id, rid)
		var can_claim := (not claimed) and state.is_reward_eligible(role_id, rid) and not state.is_experience_mode()
		host.rrect(rr, Color(0.11, 0.10, 0.24, 0.92), 8)
		host.rrect_border(rr, Color("ff7ea8") if can_claim else (Color("7be0b8") if claimed else Color(col, 0.40)), 2 if can_claim else 1, 8)
		host.rrect(Rect2(rr.position.x + 4, rr.position.y + 4, rr.size.x - 8, 28), Color(col, 0.26), 6)
		host.dtext(String(tier["icon"]), Vector2(rr.position.x + 4, rr.position.y + 7), 15, col, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x - 8)
		host.dtext(String(tier["short"]), Vector2(rr.position.x, rr.position.y + 35), 10, Color(0.94, 0.96, 1.0), HORIZONTAL_ALIGNMENT_CENTER, rr.size.x)
		var badge := ""
		var b_bg := Color(0.16, 0.18, 0.30, 0.92)
		var b_fg := Color(0.76, 0.80, 0.92)
		if claimed:
			badge = "已领"
			b_bg = Color(0.14, 0.34, 0.28, 0.92)
			b_fg = Color("9af2cc")
		elif can_claim:
			badge = "领取"
			b_bg = Color("ff5f8f")
			b_fg = Color.WHITE
		else:
			var miss := state.reward_missing_pts(role_id, rid)
			badge = "差%d" % miss if miss > 0 else "Lv.%d" % int(tier["req_lv"])
		host.rrect(Rect2(rr.position.x + 4, rr.position.y + 52, rr.size.x - 8, 19), b_bg, 5)
		host.dtext(badge, Vector2(rr.position.x + 4, rr.position.y + 54), 10, b_fg, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x - 8)

	# 四个互动按钮（实时状态：首奖 / 再聊聊 / 再摸摸 / 再去看看）
	var irows: Array = host.DETAIL_LAYOUT["interactions"]
	for ii in mini(DetailContent.INTERACTION_META.size(), irows.size()):
		var ir: Rect2 = host._rect_of(irows[ii] as Array)
		var itm: Dictionary = DetailContent.INTERACTION_META[ii]
		var aid := String(itm["id"])
		var done := state.has_daily_done(role_id, aid)
		var label := String(itm["repeat_label"]) if done else String(itm["label"])
		var tag := ""
		var tag_col := Color("ffd678")
		if aid == "present":
			tag = "+25" if done else "首赠+40"
			tag_col = Color("ff9ec4") if not done else Color("ffd678")
		else:
			if done:
				tag = "今日已领"
				tag_col = Color(0.68, 0.74, 0.88)
			else:
				tag = "+%d" % int(itm["first_aff"])
				tag_col = Color("9af2cc")
		host.rrect(ir, Color(0.09, 0.10, 0.22, 0.92), 9)
		host.rrect_border(ir, Color(0.65, 0.56, 0.92, 0.45) if not done else Color(0.45, 0.52, 0.78, 0.28), 1, 9)
		host.rrect(Rect2(ir.position.x + 8.0, ir.position.y + 7.0, 24.0, 24.0), Color(1.0, 0.55, 0.72, 0.24), 7)
		host.dtext(String(itm["icon"]), Vector2(ir.position.x + 8.0, ir.position.y + 9.0), 13, Color("ffd2e0"), HORIZONTAL_ALIGNMENT_CENTER, 24.0)
		host.dtext(label, Vector2(ir.position.x + 40.0, ir.position.y + 9.0), 14, Color(0.95, 0.97, 1.0))
		host.dtext(tag, Vector2(ir.position.x + ir.size.x - 76.0, ir.position.y + 11.0), 11, tag_col, HORIZONTAL_ALIGNMENT_RIGHT, 66.0)

	# 两张剧情卡（复用原逻辑）
	_draw_story_cards(role_id)


func _draw_story_cards(role_id: String) -> void:
	var dd: Dictionary = host.detail_data()
	var cards0: Array = dd.get("storyCards", [])
	var chapters: Array = host.story_list_for_role()
	for cidx in cards0.size():
		var sc_rect: Rect2 = host._rect_of(host.DETAIL_LAYOUT["storycards"][cidx] as Array)
		if not host.story_card_unlocked(role_id, cidx):
			host.rrect(sc_rect, Color(0.071, 0.078, 0.176, 0.94), 10)
			host.rrect_border(sc_rect, Color(0.45, 0.52, 0.78, 0.35), 1, 10)
			var lcx := sc_rect.position.x + sc_rect.size.x * 0.5
			var lcy := sc_rect.position.y + 34.0
			host.rrect(Rect2(lcx - 13.0, lcy, 26.0, 19.0), Color(0.55, 0.60, 0.74, 0.9), 4)
			host.draw_arc(Vector2(lcx, lcy), 9.0, PI, TAU, 20, Color(0.55, 0.60, 0.74, 0.9), 2.5)
			var need_lv := int((cards0[cidx] as Dictionary).get("unlockLv", 2))
			host.dtext("好感度 Lv.%d 解锁" % need_lv, Vector2(sc_rect.position.x, sc_rect.position.y + 74.0),
					10, Color(0.86, 0.89, 0.97), HORIZONTAL_ALIGNMENT_CENTER, sc_rect.size.x)
			continue
		var sc_tex: Texture2D = host.story_list_cover(String(chapters[cidx]["cover"]))
		host.rrect(sc_rect, Color(0.12, 0.13, 0.26, 0.95), 10)
		if sc_tex != null:
			var tw2 := float(sc_tex.get_width())
			var th2 := float(sc_tex.get_height())
			var sc_scale := maxf(sc_rect.size.x / tw2, sc_rect.size.y / th2)
			var src_w := sc_rect.size.x / sc_scale
			var src_h := sc_rect.size.y / sc_scale
			var src := Rect2((tw2 - src_w) * 0.5, (th2 - src_h) * 0.5, src_w, src_h)
			host.draw_texture_rect_region(sc_tex, sc_rect, src, Color.WHITE)
		host.draw_rect(Rect2(sc_rect.position.x, sc_rect.position.y + sc_rect.size.y - 26.0, sc_rect.size.x, 26.0), Color(0.05, 0.06, 0.13, 0.86))
		host.dtext(String(chapters[cidx]["title"]), Vector2(sc_rect.position.x, sc_rect.position.y + sc_rect.size.y - 20.0),
				8, Color(0.95, 0.97, 1.0), HORIZONTAL_ALIGNMENT_CENTER, sc_rect.size.x)
		host.rrect(Rect2(sc_rect.position.x + sc_rect.size.x - 50.0, sc_rect.position.y + 6.0, 44.0, 18.0), Color(0.96, 0.36, 0.56, 0.92), 9)
		host.dtext("可阅读", Vector2(sc_rect.position.x + sc_rect.size.x - 50.0, sc_rect.position.y + 8.0),
				10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 44.0)


func _draw_dialog_box(role_id: String) -> void:
	var oid := _effective_stage_outfit_id(role_id)
	var baked := bool(DetailContent.get_outfit(role_id, oid).get("has_baked_ui", false))
	var dlg: Rect2 = host._rect_of(host.DETAIL_LAYOUT["dialog"] as Array)
	if baked:
		# 彻底遮盖大肥鱼原画中烘焙的旧对话框文字与旧名牌，保留左下角 Q 版头像
		host.rrect(Rect2(138.0, 434.0, 468.0, 150.0), Color(0.078, 0.070, 0.157, 0.99), 14)
	host.rrect(dlg, Color(0.078, 0.070, 0.157, 0.99 if baked else 0.94), 14)
	host.rrect_border(dlg, Color(0.62, 0.56, 0.92, 0.42), 1, 14)
	var rname := String(DetailContent.get_role(role_id).get("name", role_id))
	host.rrect(Rect2(dlg.position.x + 14.0, dlg.position.y - 16.0, 120.0, 26.0), Color(0.14, 0.11, 0.28, 0.96), 8)
	host.rrect_border(Rect2(dlg.position.x + 14.0, dlg.position.y - 16.0, 120.0, 26.0), Color("ff9ec4"), 1, 8)
	host.dtext("%s ♥" % rname, Vector2(dlg.position.x + 24.0, dlg.position.y - 12.0), 14, Color("ff9ec4"))

	if chat_stage == "choosing":
		var cr := _chat_cancel_rect()
		host.rrect(cr, Color(0.18, 0.17, 0.32, 0.92), 7)
		host.dtext("取消", Vector2(cr.position.x, cr.position.y + 4.0), 11, Color(0.84, 0.88, 0.98), HORIZONTAL_ALIGNMENT_CENTER, cr.size.x)

	var raw_txt := _current_dlg_text()
	var vis := raw_txt.substr(0, _dlg_visible_chars())
	var wrapped: Array = host._wrap_lines(vis, dlg.size.x - 56.0, 15)
	for li in mini(3, wrapped.size()):
		host.dtext(String(wrapped[li]), Vector2(dlg.position.x + 18.0, dlg.position.y + 22.0 + float(li) * 26.0),
				15, Color(0.96, 0.97, 1.0))

	# 下一句箭头提示
	var next_r: Rect2 = host._rect_of(host.DETAIL_LAYOUT["dialog_next"] as Array)
	if chat_stage != "choosing":
		var hint := "▸" if (_dlg_is_typing() or dlg_idx < dlg_lines.size() - 1 or dlg_lines.size() > 1) else "✓"
		host.rrect(next_r, Color(1.0, 0.55, 0.75, 0.22), 8)
		host.dtext(hint, Vector2(next_r.position.x, next_r.position.y + 10.0), 16, Color("ffd2e6"), HORIZONTAL_ALIGNMENT_CENTER, next_r.size.x)


func _chat_option_rects() -> Array:
	return [
		Rect2(166.0, 354.0, 416.0, 38.0),
		Rect2(166.0, 400.0, 416.0, 38.0),
	]


func _chat_cancel_rect() -> Rect2:
	return Rect2(536.0, 464.0, 50.0, 22.0)


func _draw_chat_options() -> void:
	var opts: Array = chat_topic.get("options", [])
	var rects := _chat_option_rects()
	var tags := ["A", "B"]
	for oi in mini(opts.size(), rects.size()):
		var r: Rect2 = rects[oi]
		host.rrect(r, Color(0.13, 0.11, 0.28, 0.95), 11)
		host.rrect_border(r, Color("ff9ec4"), 1.5, 11)
		host.rrect(Rect2(r.position.x + 8.0, r.position.y + 7.0, 24.0, 24.0), Color("ff5f8f"), 6)
		host.dtext(tags[oi], Vector2(r.position.x + 8.0, r.position.y + 9.0), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 24.0)
		host.dtext(String((opts[oi] as Dictionary).get("label", "")), Vector2(r.position.x + 42.0, r.position.y + 10.0), 14, Color.WHITE)


func _draw_pat_guide(role_id: String) -> void:
	var el := _current_head_ellipse_screen(role_id)
	var c: Vector2 = el["center"]
	var rx := float(el["rx"])
	var ry := float(el["ry"])
	# 柔和椭圆形引导环（不遮挡角色脸部）
	var pts := PackedVector2Array()
	var segs := 32
	for i in segs + 1:
		var a := TAU * float(i) / float(segs)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	host.draw_polyline(pts, Color(1.0, 0.72, 0.88, 0.88), 2.5, true)
	var inner_pts := PackedVector2Array()
	for i in segs + 1:
		var a2 := TAU * float(i) / float(segs)
		inner_pts.append(c + Vector2(cos(a2) * (rx * 0.92), sin(a2) * (ry * 0.92)))
	host.draw_polyline(inner_pts, Color(0.75, 0.65, 1.0, 0.45), 1.5, true)
	# 顶部提示条（避开角色头顶区域）
	var pill := Rect2(246, 14, 420, 32)
	host.rrect(pill, Color(0.08, 0.07, 0.18, 0.92), 11)
	host.rrect_border(pill, Color("ff9ec4"), 1, 11)
	host.dtext("轻点或轻划她的头顶（轻点空白处取消）", Vector2(pill.position.x, pill.position.y + 7.0),
			13, Color("ffe3f0"), HORIZONTAL_ALIGNMENT_CENTER, pill.size.x)


## ---- 全屏看风景绘制 ----
func _scenic_choice_rects() -> Array:
	return [
		Rect2(250.0, 356.0, 500.0, 44.0),
		Rect2(250.0, 410.0, 500.0, 44.0),
	]


func _draw_scenic_mode(role_id: String) -> void:
	# 柔和夜色暗角
	host.draw_rect(Rect2(0, 0, W, H), Color(0.04, 0.03, 0.10, 0.24 * scenic_fade))
	var sc: Dictionary = DetailContent.get_role(role_id).get("scenic", {})
	# 左上返回
	host.rrect(Rect2(20, 20, 96, 36), Color(0.09, 0.08, 0.20, 0.86), 10)
	host.rrect_border(Rect2(20, 20, 96, 36), Color(0.65, 0.72, 1.0, 0.45), 1, 10)
	host.dtext("‹ 返回", Vector2(20, 29), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 96.0)
	# 顶部风景标题
	host.rrect(Rect2(360, 20, 280, 34), Color(0.09, 0.08, 0.20, 0.78), 12)
	host.dtext("★ " + String(sc.get("title", "一起看风景")), Vector2(360, 28), 14, Color("e6dcff"), HORIZONTAL_ALIGNMENT_CENTER, 280.0)
	# 右上直接看结尾
	if scenic_phase < 3:
		host.rrect(Rect2(842, 20, 138, 36), Color(0.16, 0.14, 0.34, 0.88), 10)
		host.rrect_border(Rect2(842, 20, 138, 36), Color("ff9ec4"), 1, 10)
		host.dtext("直接看结尾", Vector2(842, 29), 13, Color("ffe3f0"), HORIZONTAL_ALIGNMENT_CENTER, 138.0)

	if scenic_phase == 3:
		_draw_commemorative_card(role_id, scenic_chosen, scenic_last_date, scenic_last_gain, true)
		return

	# 选项（阶段 1）
	if scenic_phase == 1:
		var choices: Array = sc.get("choices", [])
		var crects := _scenic_choice_rects()
		for ci in mini(choices.size(), crects.size()):
			var r: Rect2 = crects[ci]
			host.rrect(r, Color(0.11, 0.09, 0.24, 0.94), 12)
			host.rrect_border(r, Color("ff9ec4"), 1.5, 12)
			host.dtext("「%s」" % String((choices[ci] as Dictionary).get("label", "")),
					Vector2(r.position.x, r.position.y + 12.0), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

	# 底部全宽电影字幕框
	var box := Rect2(90, 480, 820, 128)
	host.rrect(box, Color(0.06, 0.05, 0.14, 0.90), 16)
	host.rrect_border(box, Color(0.72, 0.62, 1.0, 0.45), 1, 16)
	var rname := String(DetailContent.get_role(role_id).get("name", role_id))
	host.dtext("%s ♥" % rname, Vector2(118, 496), 15, Color("ff9ec4"))
	var raw_txt := _current_dlg_text()
	var vis := raw_txt.substr(0, _dlg_visible_chars())
	var wrapped: Array = host._wrap_lines(vis, 760.0, 17)
	for li in mini(3, wrapped.size()):
		host.dtext(String(wrapped[li]), Vector2(118, 526.0 + float(li) * 26.0), 17, Color(0.96, 0.97, 1.0))
	var tip := "点击继续 ▸" if scenic_phase != 1 else "请选择你的回答"
	host.dtext(tip, Vector2(730, 580), 12, Color(0.78, 0.82, 0.95), HORIZONTAL_ALIGNMENT_RIGHT, 156.0)


func _draw_commemorative_card(role_id: String, choice: Dictionary, date_str: String, aff_gain: int, show_confirm: bool) -> void:
	host.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.56))
	var box := Rect2(220, 118, 560, 404)
	var rs := state.get_active_role_state(role_id)
	var use_frame := state.is_frame_unlocked(role_id) and bool(rs.get("frame_enabled", false))
	var theme: Dictionary = DetailContent.get_role(role_id).get("theme", {})
	host.draw_vgrad_rrect(box, 18.0, Color(0.11, 0.08, 0.24, 0.98), Color(0.06, 0.05, 0.14, 0.98))
	if use_frame:
		var fc_out: Color = theme.get("frame_outer", Color("9b7eff"))
		var fc_in: Color = theme.get("frame_inner", Color("ffd8f0"))
		host.rrect_border(box, fc_out, 3, 18)
		host.rrect_border(Rect2(box.position.x + 8, box.position.y + 8, box.size.x - 16, box.size.y - 16), fc_in, 1, 14)
		host.dtext("✦ " + _role_frame_title(role_id) + " ✦",
				Vector2(box.position.x, box.position.y + 16), 11, fc_in, HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	else:
		host.rrect_border(box, Color("ff9ec4"), 2, 18)

	var sc: Dictionary = DetailContent.get_role(role_id).get("scenic", {})
	host.dtext("风景纪念卡 · %s" % String(sc.get("title", "")), Vector2(box.position.x, box.position.y + 42),
			13, Color(0.78, 0.82, 0.96), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	host.dtext(String(choice.get("card_title", "")), Vector2(box.position.x, box.position.y + 74),
			24, Color("ffd6f0"), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	host.draw_line(Vector2(280, 232), Vector2(720, 232), Color(0.76, 0.68, 1.0, 0.35), 1.0)
	var body := String(choice.get("card_body", ""))
	var wl: Array = host._wrap_lines(body, 480.0, 16)
	for li in wl.size():
		host.dtext(String(wl[li]), Vector2(260, 254.0 + float(li) * 28.0), 16, Color(0.94, 0.96, 1.0))
	host.dtext("“%s”" % String(choice.get("reply", "")), Vector2(260, 352), 15, Color("ff9ec4"))
	var gain_txt := ("本次好感 +%d" % aff_gain) if aff_gain > 0 else ("体验模式（不计分）" if state.is_experience_mode() else "重温纪念（不重复加分）")
	host.dtext("记录日期：%s   ·   %s" % [date_str, gain_txt], Vector2(box.position.x, 408),
			13, Color("ffd678"), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	var btn_r := Rect2(410, 502, 180, 42) if show_confirm else Rect2(420, 466, 160, 40)
	host.rrect(btn_r, Color("ff5f8f"), 11)
	host.dtext("收下纪念卡" if show_confirm else "关闭预览", Vector2(btn_r.position.x, btn_r.position.y + 11.0),
			15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, btn_r.size.x)


## ---- 送礼确认弹窗 ----
func _draw_present_modal(role_id: String) -> void:
	host.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.56))
	var box := Rect2(230, 108, 540, 424)
	host.rrect(box, Color(0.08, 0.07, 0.18, 0.98), 16)
	host.rrect_border(box, Color("ff9ec4"), 1.5, 16)
	var rname := String(DetailContent.get_role(role_id).get("name", role_id))
	host.dtext("赠送礼物 · %s" % rname, Vector2(256, 124), 19, Color.WHITE)
	host.rrect(Rect2(726, 120, 32, 32), Color(0.20, 0.22, 0.40, 0.9), 8)
	host.dtext("×", Vector2(726, 124), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 32.0)

	var tokens := int(host.affection["tokens"])
	var tok_col := Color("ffd678") if tokens > 0 else Color("ff7a7a")
	host.dtext("当前心意代币余额：%d 枚（上限 999）" % tokens, Vector2(256, 162), 14, tok_col)
	if tokens <= 0 and not state.is_experience_mode():
		host.dtext("通关可获得心意代币", Vector2(540, 162), 13, Color("ff9ea8"))

	# 两个可选礼物卡（通用「手写便笺」 + 角色专属礼物）
	var ex_gift: Dictionary = DetailContent.get_role(role_id).get("exclusive_gift", {})
	var gifts := [
		[DetailContent.UNIVERSAL_GIFT, "通用礼物", Rect2(256, 206, 232, 126)],
		[ex_gift, "%s 专属" % rname, Rect2(512, 206, 232, 126)],
	]
	for g in gifts:
		var gd: Dictionary = g[0]
		var gid := String(gd.get("id", ""))
		var gr: Rect2 = g[2]
		var sel := (gift_selected == gid)
		host.rrect(gr, Color(0.16, 0.12, 0.30, 0.96) if sel else Color(0.10, 0.09, 0.22, 0.92), 12)
		host.rrect_border(gr, Color("ff7ea8") if sel else Color(0.45, 0.52, 0.78, 0.4), 2 if sel else 1, 12)
		host.dtext(String(gd.get("icon", "✦")), Vector2(gr.position.x + 14, gr.position.y + 12), 20, Color("ffd678"))
		host.dtext(String(gd.get("name", "")), Vector2(gr.position.x + 44, gr.position.y + 14), 16, Color.WHITE)
		host.dtext(String(g[1]), Vector2(gr.position.x + 14, gr.position.y + 44), 11, Color("b99aff"))
		var gwl: Array = host._wrap_lines(String(gd.get("desc", "")), gr.size.x - 28.0, 12)
		for li in mini(2, gwl.size()):
			host.dtext(String(gwl[li]), Vector2(gr.position.x + 14, gr.position.y + 66.0 + float(li) * 20.0), 12, Color(0.84, 0.88, 0.96))

	# 消耗与收益明细
	var first_gift := not state.has_daily_done(role_id, "present")
	var gain_val := 40 if first_gift else 25
	var _gv := gain_val
	var summary_r := Rect2(256, 352, 488, 92)
	host.rrect(summary_r, Color(0.06, 0.05, 0.14, 0.92), 10)
	host.dtext("送出对象：%s   ·   消耗：1 枚心意代币" % rname, Vector2(274, 366), 14, Color(0.93, 0.95, 1.0))
	if state.is_experience_mode():
		host.dtext("体验中，不消耗代币、不保存进度（可预览不同礼物反应）", Vector2(274, 396), 13, Color("ff9ec4"))
	elif first_gift:
		host.dtext("本次预计收益：好感度 +40（基础 +25 + 今日详情首赠额外 +15）", Vector2(274, 396), 13, Color("9af2cc"))
	else:
		host.dtext("本次预计收益：好感度 +25（今日首赠奖励已领，后续每枚 +25）", Vector2(274, 396), 13, Color("ffd678"))

	# 取消 / 确认送出
	host.rrect(Rect2(316, 468, 156, 42), Color(0.22, 0.24, 0.38, 0.95), 10)
	host.dtext("取消", Vector2(316, 479), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 156.0)
	var can_send := (tokens > 0) or state.is_experience_mode()
	host.rrect(Rect2(528, 468, 156, 42), Color("ff5f8f") if can_send else Color(0.24, 0.24, 0.30, 0.85), 10)
	host.dtext("确认送出" if can_send else "代币不足", Vector2(528, 479), 15,
			Color.WHITE if can_send else Color(0.60, 0.64, 0.72), HORIZONTAL_ALIGNMENT_CENTER, 156.0)


## ---- 顶部礼盒弹窗（好感奖励 + 纪念册）----
func _draw_giftbox_modal(role_id: String) -> void:
	host.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.56))
	var box := Rect2(130, 68, 740, 512)
	host.rrect(box, Color(0.075, 0.068, 0.165, 0.98), 16)
	host.rrect_border(box, Color(0.62, 0.58, 0.94, 0.55), 1.5, 16)

	# 分页标签
	host.rrect(Rect2(154, 82, 126, 34), Color("ff5f8f") if giftbox_tab == "rewards" else Color(0.14, 0.13, 0.26, 0.9), 9)
	host.dtext("好感奖励", Vector2(154, 90), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 126.0)
	host.rrect(Rect2(290, 82, 126, 34), Color("ff5f8f") if giftbox_tab == "album" else Color(0.14, 0.13, 0.26, 0.9), 9)
	host.dtext("纪念册", Vector2(290, 90), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 126.0)
	# 关闭
	host.rrect(Rect2(800, 82, 54, 30), Color(0.22, 0.24, 0.42, 0.92), 8)
	host.dtext("关闭", Vector2(800, 88), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 54.0)

	if giftbox_tab == "rewards":
		var has_un := state.has_unclaimed_rewards(role_id)
		host.rrect(Rect2(656, 82, 126, 34), Color("ff7ea8") if has_un else Color(0.18, 0.19, 0.30, 0.9), 9)
		host.dtext("一键领取", Vector2(656, 90), 13, Color.WHITE if has_un else Color(0.65, 0.70, 0.80), HORIZONTAL_ALIGNMENT_CENTER, 126.0)
		for i in DetailContent.REWARD_TIERS.size():
			var tier: Dictionary = DetailContent.REWARD_TIERS[i]
			var rid := String(tier["id"])
			var row_y := 142.0 + float(i) * 102.0
			var rr := Rect2(154, row_y, 692, 90)
			var col := Color(String(tier["color"]))
			var claimed := state.is_reward_claimed(role_id, rid)
			var can_claim := (not claimed) and state.is_reward_eligible(role_id, rid) and not state.is_experience_mode()
			host.rrect(rr, Color(0.11, 0.10, 0.23, 0.94), 12)
			host.rrect_border(rr, Color("ff7ea8") if can_claim else Color(0.45, 0.52, 0.78, 0.35), 1.5 if can_claim else 1, 12)
			host.rrect(Rect2(170, row_y + 18, 54, 54), Color(col, 0.24), 10)
			host.dtext(String(tier["icon"]), Vector2(170, row_y + 28), 24, col, HORIZONTAL_ALIGNMENT_CENTER, 54.0)
			host.dtext("Lv.%d（%d点） · %s" % [int(tier["req_lv"]), int(tier["req_pts"]), _reward_tier_title(role_id, tier)],
					Vector2(240, row_y + 18), 16, Color.WHITE)
			host.dtext(_reward_tier_desc(role_id, tier), Vector2(240, row_y + 48), 13, Color(0.82, 0.86, 0.95))
			var btn_r := Rect2(724, row_y + 26, 114, 38)
			if claimed:
				host.rrect(btn_r, Color(0.16, 0.36, 0.30, 0.92), 9)
				host.dtext("已领 · 查看", Vector2(btn_r.position.x, btn_r.position.y + 10), 13, Color("9af2cc"), HORIZONTAL_ALIGNMENT_CENTER, btn_r.size.x)
			elif can_claim:
				host.rrect(btn_r, Color("ff5f8f"), 9)
				host.dtext("领取", Vector2(btn_r.position.x, btn_r.position.y + 10), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, btn_r.size.x)
			else:
				host.rrect(btn_r, Color(0.18, 0.19, 0.30, 0.9), 9)
				var miss := state.reward_missing_pts(role_id, rid)
				host.dtext("还差 %d" % miss if miss > 0 else "体验预览", Vector2(btn_r.position.x, btn_r.position.y + 10),
						13, Color(0.74, 0.78, 0.88), HORIZONTAL_ALIGNMENT_CENTER, btn_r.size.x)
	else:
		# 纪念册分页
		var rs := state.get_active_role_state(role_id)
		var frame_ok := state.is_frame_unlocked(role_id)
		var frame_on := frame_ok and bool(rs.get("frame_enabled", false))
		var frame_title := _role_frame_title(role_id)
		host.rrect(Rect2(596, 82, 186, 34), Color(0.28, 0.22, 0.50, 0.95) if frame_on else Color(0.16, 0.16, 0.28, 0.9), 9)
		host.dtext("%s：%s" % [frame_title, "已开启" if frame_on else ("已关闭" if frame_ok else "Lv.6 解锁")],
				Vector2(596, 90), 12, Color("ffd8f0") if frame_on else Color(0.80, 0.84, 0.94), HORIZONTAL_ALIGNMENT_CENTER, 186.0)

		var endings: Dictionary = rs.get("scenic_endings", {})
		var sc: Dictionary = DetailContent.get_role(role_id).get("scenic", {})
		var choices: Array = sc.get("choices", [])
		host.dtext("已收集纪念卡：%d / %d（点击卡片可重看，不重复加分）" % [endings.size(), choices.size()],
				Vector2(160, 128), 13, Color(0.82, 0.86, 0.95))
		if endings.is_empty():
			var rname_a := String(DetailContent.get_role(role_id).get("name", role_id))
			var sc_title_a := String(sc.get("title", "看风景"))
			host.dtext("还没有收集到纪念卡", Vector2(130, 290), 18, Color(0.76, 0.80, 0.92), HORIZONTAL_ALIGNMENT_CENTER, 740.0)
			host.dtext("点击下方入口，和 %s 一起去「%s」看看吧" % [rname_a, sc_title_a], Vector2(130, 322), 13, Color(0.65, 0.70, 0.84), HORIZONTAL_ALIGNMENT_CENTER, 740.0)
			host.rrect(Rect2(410, 358, 180, 42), Color("ff5f8f"), 11)
			host.dtext("★ 一起看风景", Vector2(410, 369), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 180.0)
			return
		var shown_idx := 0
		for c in choices:
			var eid := String(c["id"])
			if not endings.has(eid):
				continue
			var col := shown_idx % 2
			var row := int(float(shown_idx) / 2.0)
			var cr := Rect2(166.0 + float(col) * 340.0, 160.0 + float(row) * 190.0 - album_scroll, 318.0, 170.0)
			host.rrect(cr, Color(0.11, 0.09, 0.24, 0.96), 12)
			host.rrect_border(cr, Color("ffd8f0") if frame_on else Color(0.62, 0.56, 0.92, 0.55), 2 if frame_on else 1, 12)
			host.dtext(String(c["card_title"]), Vector2(cr.position.x + 16, cr.position.y + 14), 18, Color("ffd6f0"))
			host.dtext("首获日期：%s" % String(endings[eid]), Vector2(cr.position.x + 16, cr.position.y + 44), 12, Color("ffd678"))
			var wl: Array = host._wrap_lines(String(c["card_body"]), cr.size.x - 32.0, 13)
			for li in mini(3, wl.size()):
				host.dtext(String(wl[li]), Vector2(cr.position.x + 16, cr.position.y + 70.0 + float(li) * 22.0), 13, Color(0.90, 0.93, 0.98))
			host.dtext("点击重看 ▸", Vector2(cr.position.x + cr.size.x - 96, cr.position.y + 144), 11, Color("ff9ec4"), HORIZONTAL_ALIGNMENT_RIGHT, 80.0)
			shown_idx += 1


func _draw_card_preview_modal(role_id: String, ending_id: String) -> void:
	var c := DetailContent.get_scenic_choice(role_id, ending_id)
	if c.is_empty():
		return
	var rs := state.get_active_role_state(role_id)
	var d := String((rs.get("scenic_endings", {}) as Dictionary).get(ending_id, ""))
	_draw_commemorative_card(role_id, c, d, 0, false)


## ---- Lv.9 满级短笺弹窗 ----
func _draw_note_modal(role_id: String) -> void:
	host.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.58))
	var box := Rect2(220, 130, 560, 380)
	host.draw_vgrad_rrect(box, 16.0, Color(0.12, 0.09, 0.24, 0.98), Color(0.07, 0.06, 0.15, 0.98))
	host.rrect_border(box, Color("c39bff"), 2, 16)
	var note_cfg: Dictionary = DetailContent.get_role(role_id).get("shift_end_note", {})
	host.dtext("✉ " + String(note_cfg.get("title", "值班结束短笺")), Vector2(box.position.x, 152),
			19, Color("ffd6f0"), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	host.draw_line(Vector2(260, 192), Vector2(740, 192), Color(0.76, 0.68, 1.0, 0.35), 1.0)
	var txt := state.get_shift_end_note_text(role_id)
	var wl: Array = host._wrap_lines(txt, 480.0, 16)
	for li in wl.size():
		host.dtext(String(wl[li]), Vector2(260, 218.0 + float(li) * 30.0), 16, Color(0.95, 0.97, 1.0))
	var rs := state.get_active_role_state(role_id)
	var g_on := bool(rs.get("greet_enabled", true))
	host.rrect(Rect2(308, 448, 210, 40), Color(0.22, 0.38, 0.32, 0.94) if g_on else Color(0.20, 0.20, 0.34, 0.92), 10)
	host.dtext("主页专属问候：%s" % ("开启" if g_on else "关闭"), Vector2(308, 459), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 210.0)
	host.rrect(Rect2(544, 448, 146, 40), Color("ff5f8f"), 10)
	host.dtext("收起短笺", Vector2(544, 459), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 146.0)


## ---- 语音鉴赏页签 ----
func _draw_voice_panel(role_id: String) -> void:
	var panel := Rect2(204, 118, 774, 480)
	host.rrect(panel, Color(0.068, 0.064, 0.155, 0.93), 16)
	host.rrect_border(panel, Color(0.56, 0.62, 0.92, 0.45), 1, 16)

	var all_items := state.get_voice_catalog(role_id)
	var list := _filtered_voice_items(role_id)
	host.rrect(Rect2(218, 132, 74, 28), Color("ff5f8f") if voice_filter_mode == "all" else Color(0.15, 0.14, 0.28, 0.9), 8)
	host.dtext("全部", Vector2(218, 138), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 74.0)
	host.rrect(Rect2(298, 132, 74, 28), Color("ff5f8f") if voice_filter_mode == "fav" else Color(0.15, 0.14, 0.28, 0.9), 8)
	host.dtext("收藏", Vector2(298, 138), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 74.0)
	host.dtext("正篇语音共 %d 条 · 当前显示 %d 条" % [all_items.size(), list.size()], Vector2(390, 138), 13, Color(0.82, 0.86, 0.96))

	# 章节筛选按钮：全章 + 1..9
	for idx in 10:
		var bx := 218.0 + float(idx) * 74.0
		var sel := (voice_filter_ch == idx)
		var locked := (idx > 0) and not state.is_chapter_unlocked_for_role(role_id, idx)
		var bg_c := Color("ff5f8f") if sel else (Color(0.11, 0.10, 0.20, 0.9) if locked else Color(0.15, 0.16, 0.30, 0.92))
		host.rrect(Rect2(bx, 168, 68, 26), bg_c, 7)
		var lbl := "全章" if idx == 0 else (("🔒%d" if locked else "第%d章") % idx)
		host.dtext(lbl, Vector2(bx, 173), 11, Color.WHITE if sel else (Color(0.60, 0.64, 0.76) if locked else Color(0.90, 0.94, 1.0)),
				HORIZONTAL_ALIGNMENT_CENTER, 68.0)

	# 列表容器
	var list_r := Rect2(218, 204, 746, 282)
	host.rrect(list_r, Color(0.048, 0.045, 0.11, 0.88), 10)
	if list.is_empty():
		var empty_msg := "暂无收藏语音" if voice_filter_mode == "fav" else "当前筛选下暂无语音条目"
		host.dtext(empty_msg, Vector2(list_r.position.x, list_r.position.y + 124), 15, Color(0.72, 0.76, 0.88), HORIZONTAL_ALIGNMENT_CENTER, list_r.size.x)
	else:
		var row_h := 46.0
		var first_i := maxi(0, int(floor(voice_scroll / row_h)))
		var last_i := mini(list.size() - 1, first_i + 7)
		for i in range(first_i, last_i + 1):
			var item: Dictionary = list[i]
			var ry := list_r.position.y + float(i) * row_h - voice_scroll
			if ry + row_h <= list_r.position.y or ry >= list_r.end.y:
				continue
			var rr := Rect2(list_r.position.x + 6.0, ry + 3.0, list_r.size.x - 18.0, row_h - 6.0)
			if rr.position.y < list_r.position.y or rr.end.y > list_r.end.y:
				# 裁剪边缘行，避免溢出容器
				continue
			var ch := int(item["chapter"])
			var k := String(item["key"])
			var unlocked := state.is_chapter_unlocked_for_role(role_id, ch)
			var is_playing := (voice_playing_key == k)
			host.rrect(rr, Color(0.24, 0.14, 0.32, 0.94) if is_playing else Color(0.10, 0.10, 0.22, 0.90), 8)
			host.rrect(Rect2(rr.position.x + 8, rr.position.y + 8, 56, 24), Color(0.22, 0.24, 0.44, 0.9), 6)
			host.dtext("第%d章" % ch, Vector2(rr.position.x + 8, rr.position.y + 12), 11, Color("c8d6ff"), HORIZONTAL_ALIGNMENT_CENTER, 56.0)
			if not unlocked:
				# 未解锁只显示条件，隐藏原文、收藏预览与音频入口
				host.dtext("未解锁 · %s（隐藏台词与音频）" % state.chapter_unlock_hint(role_id, ch),
						Vector2(rr.position.x + 76, rr.position.y + 11), 13, Color(0.58, 0.62, 0.74))
			else:
				var short_txt := String(item["text"])
				if short_txt.length() > 32:
					short_txt = short_txt.substr(0, 32) + "…"
				host.dtext(short_txt, Vector2(rr.position.x + 76, rr.position.y + 11), 13, Color(0.95, 0.97, 1.0))
				# 播放图标
				host.rrect(Rect2(860, rr.position.y + 6, 40, 28), Color("ff5f8f") if is_playing else Color(0.22, 0.24, 0.42, 0.9), 7)
				host.dtext("■" if is_playing else "▶", Vector2(860, rr.position.y + 10), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 40.0)
				# 收藏图标
				var fav := state.is_voice_fav(role_id, k)
				host.rrect(Rect2(908, rr.position.y + 6, 36, 28), Color(0.32, 0.26, 0.14, 0.92) if fav else Color(0.16, 0.17, 0.30, 0.9), 7)
				host.dtext("★" if fav else "☆", Vector2(908, rr.position.y + 9), 15, Color("ffd678") if fav else Color(0.75, 0.80, 0.92), HORIZONTAL_ALIGNMENT_CENTER, 36.0)

		# 滚动条指示
		var max_sc := _voice_max_scroll()
		if max_sc > 1.0:
			var frac := voice_scroll / max_sc
			var bar_h := maxf(26.0, 270.0 * (282.0 / (282.0 + max_sc)))
			host.rrect(Rect2(954, 210.0 + frac * (270.0 - bar_h), 5.0, bar_h), Color(0.70, 0.75, 0.96, 0.55), 3)

	# 底部完整字幕 + 进度 + 控制
	var bar_r := Rect2(218, 494, 746, 94)
	host.rrect(bar_r, Color(0.09, 0.08, 0.20, 0.95), 10)
	var sub_txt := voice_playing_text if voice_playing_text != "" else "点击上方已解锁语音开始试听（单句播放 / 可切连播）"
	var swl: Array = host._wrap_lines(sub_txt, 718.0, 13)
	for li in mini(2, swl.size()):
		host.dtext(String(swl[li]), Vector2(232, 502.0 + float(li) * 20.0), 13, Color(0.95, 0.97, 1.0))
	# 进度条
	var pr_w := 396.0
	host.rrect(Rect2(232, 560, pr_w, 8), Color(1, 1, 1, 0.15), 4)
	var p_ratio := clampf(voice_playing_pos / maxf(0.1, voice_playing_len), 0.0, 1.0) if voice_playing_len > 0.0 else 0.0
	host.draw_grad_rrect(Rect2(232, 560, maxf(4.0, pr_w * p_ratio), 8), 4.0, Color("ff5f8f"), Color("b99aff"))
	host.dtext("%.1fs / %.1fs" % [voice_playing_pos, voice_playing_len], Vector2(232, 542), 11, Color(0.76, 0.80, 0.92))
	# 上一首 / 停止 / 下一首 / 连播开关
	host.rrect(Rect2(646, 548, 52, 34), Color(0.18, 0.20, 0.36, 0.92), 8)
	host.dtext("⏮", Vector2(646, 556), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 52.0)
	host.rrect(Rect2(706, 548, 66, 34), Color(0.32, 0.16, 0.28, 0.94), 8)
	host.dtext("停止", Vector2(706, 557), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 66.0)
	host.rrect(Rect2(780, 548, 52, 34), Color(0.18, 0.20, 0.36, 0.92), 8)
	host.dtext("⏭", Vector2(780, 556), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 52.0)
	host.rrect(Rect2(842, 548, 120, 34), Color("ff5f8f") if voice_autoplay else Color(0.18, 0.20, 0.36, 0.92), 8)
	host.dtext("连播：开" if voice_autoplay else "模式：单句", Vector2(842, 557), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 120.0)


## ---- 换装页签 ----
func _draw_dress_panel(role_id: String) -> void:
	var panel := Rect2(688, 118, 298, 470)
	host.rrect(panel, Color(0.068, 0.064, 0.155, 0.97), 16)
	host.rrect_border(panel, Color(0.56, 0.62, 0.92, 0.45), 1, 16)
	host.dtext("换装 · 选卡试穿 / 确认穿戴", Vector2(704, 132), 14, Color("ede2ff"))

	var equipped := state.get_equipped_outfit(role_id)
	var cur_prev := dress_preview_id if dress_preview_id != "" else equipped
	var outfits: Array = DetailContent.get_role(role_id).get("outfits", [])
	for i in outfits.size():
		var o: Dictionary = outfits[i]
		var oid := String(o["id"])
		var cr := Rect2(704, 166.0 + float(i) * 114.0, 266, 102)
		var is_prev := (cur_prev == oid)
		var is_eq := (equipped == oid)
		var unlocked := state.is_outfit_unlocked(role_id, oid)
		host.rrect(cr, Color(0.16, 0.12, 0.30, 0.95) if is_prev else Color(0.10, 0.10, 0.22, 0.90), 11)
		host.rrect_border(cr, Color("ff7ea8") if is_prev else Color(0.45, 0.52, 0.78, 0.38), 2 if is_prev else 1, 11)
		# 缩略图框
		var tr := Rect2(cr.position.x + 10, cr.position.y + 10, 62, 82)
		host.rrect(tr, Color(0.06, 0.05, 0.14, 0.9), 8)
		var th := _load_tex_cached(String(o.get("thumb", o.get("path", ""))))
		if th != null:
			if String(o.get("mode", "")) == "bg" and not String(o.get("thumb", "")).contains("face"):
				# 居中裁剪角色脸部区域作缩略图
				var tw3 := float(th.get_width())
				var th3 := float(th.get_height())
				var src_w := minf(tw3, th3 * (tr.size.x / tr.size.y) * 0.65)
				var src_h := src_w * (tr.size.y / tr.size.x)
				var src_r := Rect2(clampf(tw3 * 0.37 - src_w * 0.5, 0.0, tw3 - src_w),
						clampf(th3 * 0.25 - src_h * 0.5, 0.0, th3 - src_h), src_w, src_h)
				host.draw_texture_rect_region(th, tr, src_r, Color.WHITE)
			else:
				var sc := minf(tr.size.x / float(th.get_width()), tr.size.y / float(th.get_height()))
				var dw := float(th.get_width()) * sc
				var dh := float(th.get_height()) * sc
				host.draw_texture_rect(th, Rect2(tr.position.x + (tr.size.x - dw) * 0.5, tr.position.y + (tr.size.y - dh) * 0.5, dw, dh), false)
		host.dtext(String(o["name"]), Vector2(cr.position.x + 82, cr.position.y + 12), 14, Color.WHITE)
		var wl: Array = host._wrap_lines(String(o["desc"]), 174.0, 11)
		for li in mini(2, wl.size()):
			host.dtext(String(wl[li]), Vector2(cr.position.x + 82, cr.position.y + 36.0 + float(li) * 16.0), 11, Color(0.80, 0.84, 0.94))
		var st_txt := "✓ 已穿戴" if is_eq else ("已解锁 · 点击穿戴" if unlocked else ("🔒 " + String(o["unlock_hint"])))
		var st_col := Color("9af2cc") if is_eq else (Color("ffd678") if unlocked else Color("ff9eb4"))
		host.dtext(st_txt, Vector2(cr.position.x + 82, cr.position.y + 76), 11, st_col)

	# 底部操作按钮
	var target_unlocked := state.is_outfit_unlocked(role_id, cur_prev)
	var btn_txt := "✓ 当前已穿戴" if (cur_prev == equipped and target_unlocked) else ("确认穿戴" if target_unlocked else "未解锁（可试穿）")
	host.rrect(Rect2(704, 520, 152, 40), Color("ff5f8f") if (target_unlocked and cur_prev != equipped) else Color(0.20, 0.22, 0.36, 0.92), 10)
	host.dtext(btn_txt, Vector2(704, 531), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 152.0)
	host.rrect(Rect2(866, 520, 104, 40), Color(0.20, 0.22, 0.36, 0.92), 10)
	host.dtext("恢复默认", Vector2(866, 531), 13, Color(0.90, 0.94, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 104.0)
	host.dtext("仅作用于详情页与看风景，不影响剧情与战斗", Vector2(704, 566), 10, Color(0.70, 0.74, 0.86))


## ---- 设置页签 ----
func _draw_setting_panel(role_id: String) -> void:
	var panel := Rect2(204, 118, 774, 480)
	host.rrect(panel, Color(0.068, 0.064, 0.155, 0.93), 16)
	host.rrect_border(panel, Color(0.56, 0.62, 0.92, 0.45), 1, 16)
	host.dtext("设置（实时预览，修改自动保存）", Vector2(226, 134), 16, Color.WHITE)

	# 1. 全局声音（三路独立）
	host.dtext("全局声音", Vector2(226, 164), 13, Color("b99aff"))
	var rows := [
		["音乐音量（BGM）", "vol_bgm", "mute_bgm", 192.0],
		["音效音量（SFX）", "vol_sfx", "mute_sfx", 236.0],
		["语音音量（Voice）", "vol_voice", "mute_voice", 280.0],
	]
	for row in rows:
		var lbl := String(row[0])
		var vk := String(row[1])
		var mk := String(row[2])
		var ry := float(row[3])
		var v := clampf(float(state.prefs.get(vk, 1.0)), 0.0, 1.0)
		var muted := bool(state.prefs.get(mk, false))
		host.dtext(lbl, Vector2(236, ry - 4.0), 13, Color(0.92, 0.95, 1.0))
		# 滑条轨道
		host.rrect(Rect2(396, ry, 328, 8), Color(1, 1, 1, 0.16), 4)
		var fill_w := maxf(4.0, 328.0 * (0.0 if muted else v))
		host.draw_grad_rrect(Rect2(396, ry, fill_w, 8), 4.0, Color("ff5f8f"), Color("b99aff"))
		host.draw_circle(Vector2(396.0 + 328.0 * (0.0 if muted else v), ry + 4.0), 8.0, Color.WHITE)
		host.dtext("%d%%" % int(round((0.0 if muted else v) * 100.0)), Vector2(736, ry - 5.0), 13, Color("ffd678"))
		host.rrect(Rect2(820, ry - 11.0, 126, 28), Color(0.38, 0.16, 0.24, 0.94) if muted else Color(0.16, 0.20, 0.34, 0.92), 8)
		host.dtext("已静音" if muted else "开启中", Vector2(820, ry - 5.0), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 126.0)

	# 2. 全局阅读（打字速度）
	host.dtext("全局阅读 · 打字速度", Vector2(226, 314), 13, Color("b99aff"))
	var sp_defs := [["slow", "慢 (18字/s)"], ["normal", "标准 (30字/s)"], ["fast", "快 (60字/s)"], ["instant", "瞬显"]]
	var cur_sp := String(state.prefs.get("typing_speed", "normal"))
	for si in sp_defs.size():
		var sd: Array = sp_defs[si]
		var sr := Rect2(390.0 + float(si) * 116.0, 338.0, 104.0, 32.0)
		var sel := (cur_sp == String(sd[0]))
		host.rrect(sr, Color("ff5f8f") if sel else Color(0.15, 0.16, 0.30, 0.92), 8)
		host.dtext(String(sd[1]), Vector2(sr.position.x, sr.position.y + 8.0), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x)

	# 3. 全局操作
	host.dtext("全局操作", Vector2(226, 380), 13, Color("b99aff"))
	var toggles := [
		["reduce_motion", "减少动效", Rect2(236, 404, 218, 36)],
		["pat_direct", "点按钮直接轻抚", Rect2(474, 404, 228, 36)],
		["scenic_auto", "风景自动推进", Rect2(722, 404, 224, 36)],
	]
	for tg in toggles:
		var on := bool(state.prefs.get(String(tg[0]), false))
		var r: Rect2 = tg[2]
		host.rrect(r, Color(0.18, 0.36, 0.30, 0.94) if on else Color(0.15, 0.16, 0.30, 0.92), 9)
		host.rrect_border(r, Color("9af2cc") if on else Color(0.45, 0.52, 0.78, 0.35), 1, 9)
		host.dtext("%s：%s" % [String(tg[1]), "开" if on else "关"], Vector2(r.position.x, r.position.y + 9.0),
				13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

	# 4. 当前角色专属设置
	var rname := String(DetailContent.get_role(role_id).get("name", role_id))
	host.dtext("%s 专属设置" % rname, Vector2(226, 448), 13, Color("b99aff"))
	var note_ok := state.is_note_unlocked(role_id)
	var rs := state.get_active_role_state(role_id)
	var gr_on := note_ok and bool(rs.get("greet_enabled", true))
	var gr_r := Rect2(236, 468, 320, 36)
	host.rrect(gr_r, Color(0.22, 0.36, 0.32, 0.92) if gr_on else Color(0.15, 0.16, 0.28, 0.90), 9)
	var gr_lbl := "使用 Lv.9 专属主页问候：%s" % ("开" if gr_on else "关") if note_ok else "专属主页问候（领取 Lv.9 奖励后可开启）"
	host.dtext(gr_lbl, Vector2(gr_r.position.x, gr_r.position.y + 9.0), 12, Color.WHITE if note_ok else Color(0.64, 0.68, 0.80), HORIZONTAL_ALIGNMENT_CENTER, gr_r.size.x)

	# 恢复默认偏好按钮
	host.rrect(Rect2(760, 536, 186, 38), Color(0.24, 0.18, 0.36, 0.94), 9)
	host.rrect_border(Rect2(760, 536, 186, 38), Color("ff9ec4"), 1, 9)
	host.dtext("恢复默认偏好设置", Vector2(760, 546), 13, Color("ffe3f0"), HORIZONTAL_ALIGNMENT_CENTER, 186.0)
	host.dtext("恢复默认只重置偏好，不会清除好感、服装、奖励与回忆", Vector2(236, 548), 12, Color(0.70, 0.74, 0.86))


func _draw_toast() -> void:
	if host.detail_toast_t <= 0.0 or host.detail_toast == "":
		return
	var ta := clampf(host.detail_toast_t / 0.45, 0.0, 1.0)
	var tw: float = host.font.get_string_size(host.detail_toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 44.0
	host.rrect(Rect2(W * 0.5 - tw * 0.5, H - 64.0, tw, 38.0), Color(0.05, 0.06, 0.12, 0.94 * ta), 12)
	host.rrect_border(Rect2(W * 0.5 - tw * 0.5, H - 64.0, tw, 38.0), Color(1.0, 0.62, 0.77, 0.88 * ta), 1, 12)
	host.dtext(host.detail_toast, Vector2(W * 0.5 - tw * 0.5, H - 51.0), 15, Color(1, 1, 1, ta), HORIZONTAL_ALIGNMENT_CENTER, tw)
