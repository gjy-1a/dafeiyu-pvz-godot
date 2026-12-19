extends RefCounted
## 星湾小屋。原始存档的可选 meta 字段由 DetailState 做校验和回滚。
const C = preload("res://scripts/DetailContent.gd")
const Battle = preload("res://scripts/TideBattle.gd")
const ROOMS = ["客厅","厨房","阁楼","花园","藏书室","海边"]
const TABS = ["小屋","来信","相册","远征","手册","存档"]
const INK = Color("171931ef")
const LIGHT = Color("fff6eb")
const SEA = Color("8af1e0")
const MUTED = Color("cacedf")
const GOLD = Color("ffda98")
const FULL = Rect2(0,0,1000,640)
# 邀请，选项 A/B，回信 A/B，独白，特别称呼，游戏内生日，回忆名
const LETTERS = {
"deepseek":["我把最后一块鲸鱼蛋糕藏起来了。猜猜在哪？","在冰箱里","在你肚子里","猜对一半，冰箱里还有你的那份。","嘘……鲸鱼也会饿的嘛！","奶油沾到鼻尖了？那就当是浪花吧。","小船长","01-20","鲸鱼的秘密"],
"chatgpt":["纸飞机试飞成功，想让它往哪里飞？","飞去灯塔","飞到我手里","灯塔上的风很大，我带你一起飞。","伸手。它的机翼里夹了一封给你的信。","飞过云层以后，最想降落的还是这里。","领航员","11-30","纸翼来信"],
"claude":["旧书里夹着一片枫叶。要替它找个新家吗？","夹进日记","做成书签","我会把今天也写在那一页。","那我替你系一根琥珀色的线。","风把书吹回第一页。再陪我读一遍好吗？","共读人","03-14","枫叶的背面"],
"gemini":["我发现一对双星！快来给它们起名。","糖和盐","你和我","那我一定是糖，尝一口就知道。","好呀，抬头就能看见我们两个。","耳机分你一边。这首歌里有星星的声音。","另一颗星","12-06","双星合奏"],
"grok":["有人说我把厨房烧了。你信吗？","先看证据","带灭火器来","证据是一块焦到发亮的面包。","带两瓶，另一瓶给我的自尊心降温。","别笑了。我烤了第二炉，这次特意留给你。","同谋","11-04","焦糖边缘"],
"glm":["值夜记录缺了最后一行。你帮我补上？","今夜无事","有人等你","准确。不过，还要加一句月色很好。","……这条我想抄在自己的本子上。","只有和你一起值夜时，我才盼着天迟一点亮。","搭档","08-31","巡夜手记"],
"qwen":["花园有两条小路。今天不看地图，走哪条？","沿水声走","沿花香走","走到尽头，是一座只够两个人坐的桥。","当心，花瓣落在你肩上了。","原来偶尔不做计划，也能刚好遇见你。","同行人","04-11","岔路一刻"],
"kimi":["我找到一张没有终点的车票，背面是空的。","写上回家","留给明天","好。下一站，我们一起下车。","那就先夹在这一页，明天再接着读。","窗外灯火一格一格地退去。这里可以慢一点。","同座","10-09","未写的终点"]
}
const DUOS = [
["deepseek","chatgpt","你的蛋糕怎么还会长出尾巴？","因为有只小鲸鱼躲在桌布下面。"],
["claude","gemini","晚霞该涂橙色，还是紫色？","把画纸转一转，两种颜色就能在海面相遇了。"],
["qwen","kimi","在书架后面睡着啦？我带了毯子。","我只是在闭着眼睛……读下一页。"],
["grok","glm","我给群里发了三十张面包照片。","已静音。最好吃的那张我保存了。"]
]
var g
var battle
var page = ""
var modal = ""
var hits = []
var room = 0
var rid = "deepseek"
var hint = ""
var msg = ""
var msg_t = 0.0
var fish = -1.0
var trip = ""
var option = 0
var duo = 0
var slot = 0
var pending = ""
var preview = ""
var zoom = 1.0
var pan = Vector2.ZERO
var fingers = {}
var drag = Vector2.ZERO
var moved = false
var swipe = null
var simulated = null
var intro_voice = false
var idle = 0.0
var seconds = 0.0
var bg = {}
var art = {}
var active_day = ""
var last_mode = false
var placing = false
var paused_app = false
var return_page = ""
var page_id = 0

func _init(owner):
	g = owner
	battle = Battle.new(self)

func state():
	if g.aff_boost_mode:
		if simulated == null:
			simulated = g.detail_state.meta.get("bay",{}).duplicate(true)
		return simulated
	simulated = null
	if not g.detail_state.meta.has("bay"):
		g.detail_state.meta.bay = {}
	return g.detail_state.meta.bay

func day():
	var real=g.detail_state.effective_date()
	var prev=state().get("day","")
	return prev if prev>real else real

func lead():
	var k = state().get("lead","deepseek")
	return k if LETTERS.has(k) else "deepseek"

func count(key):
	return int(state().get(key,0))

func name_of(k):
	return g.PLANTS[k].name

func notify(s):
	msg = s
	msg_t = 2.6

func change(fields, feedback=""):
	var snapshot = state().duplicate(true)
	state().merge(fields,true)
	if not g.aff_boost_mode and not g.detail_state.commit_atomic():
		g.detail_state.meta.bay = snapshot
		notify("写入失败，已还原")
		return false
	if feedback != "":
		notify(feedback)
	return true

func add_person(k):
	if state().get("seen_"+k,"") == day(): return
	change({"seen_"+k:day(),"days_"+k:count("days_"+k)+1})

func nick(k):
	return LETTERS[k][6] if g.affection_lv(k)>=3 else "指挥官"

func greet(k):
	var hour = Time.get_time_dict_from_system().hour
	if day().right(5)==LETTERS[k][7]:
		return "今天是我的生日。留下来一起吹蜡烛吧！"
	if idle>60: return "还在吗？我把窗边的位置留给了你。"
	if g.affection_lv(k)>=9 and count("days_"+k)>1 and g.detail_state.get_active_role_state(k).get("greet_enabled",true):
		var lines9=C.get_role(k).get("lv9_greetings",[])
		if not lines9.is_empty(): return lines9[count("days_"+k)%lines9.size()][0]
	var s = "夜深了" if hour<5 or hour>=23 else ("早上好" if hour<11 else ("午安" if hour<17 else "晚上好"))
	return s+"，"+nick(k)+"。"+g.PLANTS[k].quote

func motion():
	return not g.detail_state.prefs.get("reduce_motion",false)

func tick(dt):
	if paused_app or g.selftest_mode: return
	if last_mode!=g.aff_boost_mode:
		active_day=""
		last_mode=g.aff_boost_mode
	idle += dt
	if msg_t>0: msg_t-=dt
	if fish>=0: fish += dt
	if page!="相册" and bg.size()>2:
		for k in bg.keys():
			if k!=room and k!=destination_for(rid): bg.erase(k)
	if not g.aff_boost_mode:
		simulated=null
		seconds+=dt
		if seconds>=60:
			change({"seconds":count("seconds")+int(seconds)})
			seconds=0
	if g.mode=="menu" and g.intro==null and not g.profile_open and g.boost_dialog_phase=="":
		if active_day!=day():
			active_day=day()
			add_person(lead())
			refresh_tasks()
		if not intro_voice:
			intro_voice=true
			if state().get("login","")!="": play_line(lead(),state().login)
	if g.bgm_player!=null and g.detail_state!=null:
		var bv = g.detail_state.effective_bgm_vol()
		var talking = g.voice_player!=null and g.voice_player.playing
		var target = -80.0 if bv<0.001 else -9.0+linear_to_db(bv)-(10.0 if talking else 0.0)
		g.bgm_player.volume_db = move_toward(g.bgm_player.volume_db,target,dt*55.0)
	battle.tick(dt)

func background(on):
	paused_app=on
	if on:
		fingers.clear()
		swipe=null
		g.voice_stop()
		if g.mode=="play": g.paused=true
		if seconds>1 and not g.selftest_mode and not g.aff_boost_mode:
			if change({"seconds":count("seconds")+int(seconds)}): seconds=0.0

func refresh_tasks():
	var ts=Time.get_unix_time_from_datetime_string(day()+"T00:00:00")
	var week=int((ts+259200)/604800)
	if state().get("day","")!=day():
		change({"day":day(),"today_mail":0,"today_kills":0,"today_gift":0,"d_claim":0})
	if count("week")!=week:
		change({"week":week,"weekly":0,"w_claim":0})

func lines(k):
	var out=[]
	for e in g.detail_state.get_voice_catalog(k):
		if g.detail_state.is_chapter_unlocked_for_role(k,e.chapter): out.append(e)
	return out

func play_line(k,key=""):
	if not g.voice_on: return false
	if key=="":
		var a=lines(k)
		if a.size()==0: return false
		key=a.pick_random().key
	if not key.begins_with(k+"/") or not g.detail_state.is_voice_key_unlocked(k,key): return false
	g.voice_play_key(key)
	return true

func art_for(k,oid=""):
	if oid=="": oid=g.detail_state.get_equipped_outfit(k)
	var data=C.get_outfit(k,oid)
	if data.get("has_baked_ui",false): return null
	var path=data.get("path","")
	if not art.has(path):
		if art.size()>=4: art.erase(art.keys()[0])
		art[path]=load(path) if ResourceLoader.exists(path) else null
	return art[path]

func room_bg(i):
	if not bg.has(i):
		if bg.size()>=6: bg.erase(bg.keys()[0])
		bg[i]=load("res://assets/harbor/r%d.webp"%i)
	return bg[i]

func cover(t,r=FULL):
	if t==null: return
	var s=t.get_size()
	var f=maxf(r.size.x/s.x,r.size.y/s.y)
	g.draw_texture_rect_region(t,r,Rect2((s-r.size/f)*0.5,r.size/f))

func portrait(k,oid=""):
	var t=art_for(k,oid)
	if t!=null: cover(t)
	else:
		cover(room_bg(5))
		var f=load("res://assets/fine/%s.png"%k)
		var w=630.0*f.get_width()/f.get_height()
		g.draw_texture_rect(f,Rect2(460-w/2,6,w,630),false)

func txt(s,x,y,size=18,c=LIGHT,w=-1,center=false):
	var t=str(s)
	if w>0:
		while size>11 and g.font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w: size-=1
	g.text(t,Vector2(x,y),size,c,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w)

func box(r,c=INK):
	g.rrect(r,c,15)
	g.rrect_border(r,Color("d4dcff40"),1,15)

func button(id,label,x,y,w,h=42,select=false,size=16):
	var r=Rect2(x,y,w,h)
	box(r,SEA if select else Color("232641f5"))
	txt(label,x+6,y+h*.5+size*.34,size,Color("132535") if select else LIGHT,w-12,true)
	hits.append([r,id])

func sprite(k,x,y,height):
	var t=g.tex.get(k)
	if t==null: return
	var w=height*t.get_width()/float(t.get_height())
	g.draw_texture_rect(t,Rect2(x-w/2,y-height,w,height),false)

func lights():
	if not motion(): return
	var t=g.menu_ambient_t
	for i in 21:
		var p=Vector2(fmod(i*181+sin(t*.45+i)*18+24,1000),640-fmod(t*(6+i%4)+i*63,620))
		var a=0.3+0.25*sin(i+t*1.5)
		g.draw_circle(p,1.9,Color(1,.91,.7,a))
		g.draw_texture_rect(g._get_glow_tex(),Rect2(p-Vector2(11,11),Vector2(22,22)),false,Color(1,.81,.52,a*.48))

func open(s):
	page=s
	placing=false
	modal=""
	hits.clear()
	msg_t=0
	fish=-1
	hint=""
	preview=""
	page_id=0
	g.voice_stop()
	if page!="":
		refresh_tasks()
		add_person(rid)

func menu_clear():
	return g.mode=="menu" and g.intro==null and not g.detail_open and not g.profile_open and not g.story_reader_open and not g.aff_boost_pwd_open and g.boost_dialog_phase==""

func can_view():
	var u=g.detail_ui
	return g.detail_open and not g.story_reader_open and not g.story_list_open and not u.scenic_active and not u.pat_active and u.chat_stage=="" and u.modal=="" and u.preview_card_ending=="" and not g.aff_boost_pwd_open and g.boost_dialog_phase==""

func go_detail(k):
	return_page=page
	open("")
	g.profile_sel=k
	g.profile_open=true
	g.open_detail()

func show_full(k,oid=""):
	preview=k
	option=oid
	zoom=1.0
	pan=Vector2.ZERO
	fingers.clear()
	hits.clear()
	swipe=null
	g.detail_ui.stop_voice_gallery()

func shift(dir):
	var k=g.PLANT_ORDER[(g.PLANT_ORDER.find(g.profile_sel)+dir+8)%8]
	g.profile_sel=k
	g.detail_ui.on_switch_role(k)
	hits.clear()

func back():
	if placing:
		placing=false
		hits.clear()
		return true
	if preview!="":
		preview=""
		fingers.clear()
		hits.clear()
		return true
	if battle.back(): return true
	if page=="":
		if return_page!="" and can_view() and g.detail_tab=="interact":
			g.close_detail()
			return true
		return false
	if modal!="":
		modal=""
		fish=-1
		g.voice_stop()
	elif page!="小屋": open("小屋")
	else: open("")
	hits.clear()
	return true

func clamp_pan():
	var d=Vector2(500,320)*(zoom-1.0)
	pan=pan.clamp(-d,d)

func viewer_input(e):
	if e is InputEventKey: return false
	if e is InputEventMouseButton and e.pressed and e.button_index in [4,5]:
		zoom=clampf(zoom+(0.2 if e.button_index==4 else -0.2),1,3)
		clamp_pan()
		return true
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		var id=e.index if e is InputEventScreenTouch else -1
		if e.pressed:
			if fingers.is_empty(): moved=false
			fingers[id]=g._screen_to_game(e.position)
			drag=fingers[id]
			if fingers.size()>1: moved=true
		elif fingers.has(id):
			fingers.erase(id)
			if not moved and fingers.is_empty(): back()
	elif (e is InputEventScreenDrag or e is InputEventMouseMotion) and fingers.size()>0:
		var idx=e.index if e is InputEventScreenDrag else -1
		if not fingers.has(idx): return true
		var p=g._screen_to_game(e.position)
		if p.distance_to(drag)>7: moved=true
		if fingers.size()==2:
			var keys=fingers.keys()
			var ref=fingers[keys[1] if keys[0]==idx else keys[0]]
			var prev=maxf(2,fingers[idx].distance_to(ref))
			zoom=clampf(zoom*p.distance_to(ref)/prev,1,3)
		else: pan+=p-fingers[idx]
		fingers[idx]=p
		clamp_pan()
	return true

func input(e):
	if e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey: idle=0
	if e is InputEventKey and e.keycode==KEY_ESCAPE: return false
	if preview!="": return viewer_input(e)
	if e is InputEventKey: return page!="" or battle.blocking()
	if e is InputEventScreenDrag and swipe!=null: return true
	if not (e is InputEventScreenTouch or e is InputEventMouseButton): return false
	var p=g._screen_to_game(e.position)
	if e.pressed and not FULL.has_point(p): return true
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT: return false
	if not e.pressed:
		if swipe!=null:
			var delta=p-swipe
			swipe=null
			if can_view() and absf(delta.x)>85 and absf(delta.y)<absf(delta.x)*.65: shift(-1 if delta.x>0 else 1)
			return true
		return false
	if battle.tap(p): return true
	if placing and Rect2(130,105,680,357).has_point(p):
		change({"itemx"+str(slot):clampi(int(p.x),180,762),"itemy"+str(slot):clampi(int(p.y),185,445)})
		return true
	if (menu_clear() or can_view()) and FULL.has_point(p):
		for entry in hits:
			if entry[0].has_point(p):
				var action=entry[1]
				hits.clear()
				perform(action)
				g.sfx("click")
				return true
		if can_view() and Rect2(215,96,460,300).has_point(p) and g.detail_tab in ["interact","dress"]:
			swipe=p
			return true
	return page!=""

func paint():
	hits.clear()
	if preview!="":
		g.draw_set_transform(Vector2(500,320)*(1.0-zoom)+pan,0,Vector2(zoom,zoom))
		portrait(preview,option)
		g.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		return
	if g.mode!="menu":
		battle.draw()
	elif can_view():
		button("view","欣赏",212,55,82,36)
		button("pin","设为看板",300,55,112,36)
		if g.detail_tab=="voice":
			button("random","随机听",420,55,94,36)
			button("login","设为登录语音",520,55,144,36)
	elif menu_clear():
		if page=="":
			button("start","星湾小屋",24,23,130,43,true,18)
			button("exp","远征",162,23,88,43)
			if state().get("lead","")!="":
				button("visit","问候 · "+name_of(lead()),262,23,160,43)
			if count("today_mail")==0: g.draw_circle(Vector2(151,25),6,Color("fc8c94"))
		else:
			hub()
	if msg_t>0:
		box(Rect2(245,474,510,48))
		txt(msg,259,505,17,GOLD,482,true)

func hub():
	cover(room_bg(room))
	lights()
	g._draw_vgrad_rect(Rect2(0,0,1000,182),Color("111634e0"),Color("11163400"))
	g._draw_vgrad_rect(Rect2(0,425,1000,215),Color("11163400"),Color("111634dd"))
	txt("星湾小屋",28,43,28,LIGHT)
	txt("体验中 · 不存档" if g.aff_boost_mode else day().substr(5).replace("-","  /  ")+"   ·   "+ROOMS[room],29,69,14,SEA)
	for j in 6: button("tab"+str(j),TABS[j],202+j*109,21,99,45,page==TABS[j])
	button("back","返回",875,21,98,45)
	if page=="小屋":
		house()
	else:
		box(Rect2(28,91,944,520),Color("151730f5"))
		match page:
			"来信": letters()
			"远征": voyage()
			"手册": journal()
			"相册": album()
			"存档": slots()
	if modal!="":
		hits.clear()
		g.draw_rect(FULL,Color("0c1229af"))
		if modal=="date" or modal=="memory":
			var destination=destination_for(rid)
			cover(room_bg(destination))
			var fine=g.fine_tex.get(rid)
			if fine!=null:
				var w=720.0*fine.get_width()/fine.get_height()
				g.draw_texture_rect(fine,Rect2(500-w*.5,14,w,720),false)
			lights()
			box(Rect2(110,405,780,202))
			txt(name_of(rid)+"   /   "+ROOMS[destination]+"   ·   "+LETTERS[rid][8],145,450,23,GOLD)
			txt(LETTERS[rid][5],145,492,19,LIGHT,712)
			if modal=="date":
				button("keep0","把这一刻画下来",145,530,330,48,true)
				button("keep1","陪她多坐一会儿",506,530,345,48)
			else:
				txt(trip,145,555,19,SEA,700)
		elif modal=="duo":
			var pair=DUOS[duo]
			box(Rect2(134,138,732,344))
			txt("小屋群聊   /   "+["消失的蛋糕","两种晚霞","安静的书架","深夜禁言"][duo],170,192,23,GOLD)
			for i in 2:
				sprite(pair[i],211,325+i*108,95)
				txt(name_of(pair[i]),285,260+i*108,16,SEA)
				txt(pair[2+i],285,300+i*108,19,LIGHT,545)
			button("nextduo","下一段",650,413,166)
		elif modal=="check":
			box(Rect2(230,204,540,230))
			txt("确认"+("写入" if pending=="save" else "读取")+"存档 "+str(slot+1)+"？",264,270,24,GOLD)
			txt("将替换此槽位原有快照。" if pending=="save" else "将替换当前进度。请先保留其他槽位备份。",264,315,17,LIGHT,477)
			button("ok","确认",270,360,213,44,true)
			button("back","取消",514,360,213,44)
		elif modal=="fish":
			box(Rect2(140,235,720,197))
			txt("浮标进入薄荷色水域时收线",170,280,22,GOLD)
			box(Rect2(170,307,660,24))
			g.rrect(Rect2(425,307,150,24),SEA,8)
			g.draw_circle(Vector2(500+sin(fish*2.7)*320,319),10,Color("ff8267"))
			button("catch","收线",355,362,290,48,true)
		button("back","关闭",862,17,110,44)

func decor(index,x,y):
	var p=Vector2(x,y)
	g.rrect(Rect2(x-43,y-6,86,11),Color("19173366"),5)
	match index:
		0:
			g.rrect(Rect2(x-24,y-39,48,36),Color("496abb"),7)
			g.rrect(Rect2(x-29,y-40,58,9),Color("e0e7fb"),4)
			for j in 5:
				var stem=p+Vector2((j-2)*14,-64-13*sin(j*2.1))
				g.draw_line(p+Vector2(0,-37),stem,Color("718f6d"),3)
				for m in 6: g.draw_circle(stem+Vector2.from_angle(m*TAU/6)*7,6,Color("dbceff") if j%2 else Color("7fb8ed"))
				g.draw_circle(stem,4,GOLD)
		1:
			g.draw_line(p,p-Vector2(0,95),Color("905a38"),6)
			g.rrect(Rect2(x-25,y-9,50,8),Color("9c6549"),4)
			g.draw_texture_rect(g._get_glow_tex(),Rect2(x-90,y-187,180,180),false,Color("ffc384a9"))
			g.draw_colored_polygon(PackedVector2Array([p+Vector2(-31,-80),p+Vector2(-21,-122),p+Vector2(21,-122),p+Vector2(31,-80)]),Color("ffe4a9"))
			g.draw_line(p+Vector2(-30,-80),p+Vector2(30,-80),Color("ffb35f"),3)
		2:
			g.rrect(Rect2(x-63,y-37,126,28),Color("72412f"),5)
			g.rrect(Rect2(x-67,y-43,134,11),Color("cc8864"),4)
			for j in [-1,1]:g.rrect(Rect2(x+j*54-5,y-17,10,17),Color("61372c"),3)
			for j in 3:
				g.rrect(Rect2(x-36+j*3,y-56-12*j,72,12),[Color("497e87"),Color("786d96"),Color("ae6364")][j],3)
				g.rrect(Rect2(x-27+j*3,y-53-12*j,60,6),Color("fff1d9"),2)

func furniture():
	for i in 3:
		var x=count("itemx"+str(i))
		var y=count("itemy"+str(i))
		if x>0: decor(i,clampi(x,180,762),clampi(y,185,445))
	if not placing:
		button("furnish","布置",817,68,153,41)
		return
	hits.clear()
	box(Rect2(38,466,925,143))
	txt("阁楼布置    /    选中家具，再轻触房间放置",60,504,19,GOLD)
	for j in 3:button("item"+str(j),["绣球花","落地灯","小书桌"][j],62+j*168,536,149,48,slot==j)
	button("remove","收起所选",581,536,155,48)
	button("back","完成",753,536,182,48,true)

func house():
	for i in 6:
		button("room"+str(i),ROOMS[i],25,111+i*59,110,46,room==i)
	var t=g.menu_ambient_t if motion() else 0.0
	if room==2:
		var deco=count("deco")
		for j in 9:
			var p=Vector2(194+65*j,110+55*sin(j*PI/8))
			g.draw_line(Vector2(p.x,0),p,Color("eddbb88a"),1.2)
			var color=[GOLD,SEA,Color("ff9eb7")][deco%3]
			g.draw_circle(p,4+deco*2,color)
			g.draw_texture_rect(g._get_glow_tex(),Rect2(p-Vector2(28,28),Vector2(56,56)),false,color)
	if room==3 and count("seed")>0:
		for j in 5:
			var p=Vector2(230+j*87,440)
			g.draw_line(p,p-Vector2(0,30),Color("96d69a"),4)
			for m in 6: g.draw_circle(p-Vector2(0,30)+Vector2.from_angle(m*TAU/6)*8,7,Color("ffbed7"))
			g.draw_circle(p-Vector2(0,30),6,GOLD)
	if room==2:
		furniture()
		if placing: return
	var ids=[rid]
	for j in 8:
		var k=g.PLANT_ORDER[(j+room+int(t/24))%8]
		if k!=rid and ids.size()<3: ids.append(k)
	for i in 3:
		var k=ids[i]
		var x=263+i*211+sin(t*.48+i*3)*36
		var y=441.0+sin(t*4+i)*3-i*12
		var ht=(208 if i==0 else 150)+2*sin(t*2.2+i)
		g.rrect(Rect2(x-46,y-6,92,13),Color("14122f60"),6)
		sprite(k,x,y,ht)
		box(Rect2(x-60,y-ht-36,120,30),INK)
		txt(name_of(k),x-58,y-ht-15,15,SEA if i==0 else LIGHT,116,true)
		hits.append([Rect2(x-78,y-ht-36,156,ht+40),"person"+k])
	button("detail","角色详情",817,118,153)
	button("pin","看板 · "+name_of(lead()),817,171,153)
	button("random","听她说话",817,224,153)
	button("date","约会  Lv.7",817,277,153)
	button("gift","送便当  ×"+str(count("meal")),817,330,153)
	button("party","庆生" if day().right(5)==LETTERS[rid][7] else "生日 "+LETTERS[rid][7],817,383,153)
	box(Rect2(25,466,948,145))
	var mood="开心" if state().get("gift_"+rid,"")==day() else ("害羞" if state().get("mail_"+rid,"")==day() else ("困倦" if Time.get_time_dict_from_system().hour<6 else "自在"))
	txt(name_of(rid)+"   ·   "+mood+"   /   相伴 %d 天"%count("days_"+rid),50,502,20,GOLD)
	txt(hint if hint!="" else greet(rid),50,545,19,LIGHT,629)
	txt("花朵  %d     鲜鱼  %d     贝壳  %d    ·    轻触同伴或左右换人"%[count("flower"),count("fish"),count("shell")],50,582,15,MUTED)
	button("prev","‹",706,488,50)
	button("next","›",769,488,50)
	button("mail","来信",832,488,110)
	var label=["听听大家的闲聊","做便当 · 花或鱼 ×1","更换灯饰 · 2 贝壳","播种" if count("seed")==0 else "摘花","读她的故事","抛竿钓鱼"][room]
	button("work",label,706,545,236,46,true)

func letters():
	for i in 8:
		var k=g.PLANT_ORDER[i]
		var unread=state().get("mail_"+k,"")!=day()
		button("person"+k,name_of(k)+("  •" if unread else ""),53,113+i*59,181,47,k==rid)
	var l=LETTERS[rid]
	txt(name_of(rid)+"   /   星湾信箱",277,157,26,GOLD)
	txt("Lv.5 解锁第二封信   ·   每天一次回信",278,193,15,MUTED)
	var extra=g.affection_lv(rid)>=5 and int(Time.get_unix_time_from_datetime_string(day()+"T00:00:00")/86400)%2==0
	if state().get("mail_"+rid,"")==day():
		extra=count("alt_"+rid)==1
	var current=l if not extra else ["今天轮到我值夜。你想听什么？","说说今天吧","听听海浪",l[5],"好。把窗户打开一点，就听得清了。"]
	box(Rect2(279,227,643,67),Color("303858"))
	txt(current[0],302,269,19,LIGHT,590)
	if state().get("mail_"+rid,"")==day():
		var opt=count("reply_"+rid)%2
		txt(current[opt+1],286,357,22,SEA,626)
		txt(current[opt+3],286,430,19,LIGHT,630)
		txt("已送达   ·   明天见",286,551,16,MUTED)
	else:
		button("reply0",current[1],282,356,308,65,true)
		button("reply1",current[2],608,356,308,65)
	button("duo","小屋群聊",700,523,212,49)

func destination_for(k):
	return {"chatgpt":3,"deepseek":5,"claude":4,"gemini":2,"qwen":3,"glm":0,"grok":1,"kimi":4}[k]

func album():
	txt("一起度过的日子",57,143,25,GOLD)
	txt("点击卡片重温约会   ·   打开原画后轻触退出",387,141,16,MUTED)
	for i in 8:
		var k=g.PLANT_ORDER[i]
		var x=54+(i%4)*225
		var y=170+floori(i/4.0)*210
		var owned=count("trip_"+k)>0
		var r=Rect2(x,y,211,141)
		cover(room_bg(destination_for(k)),r)
		if owned:
			sprite(k,x+105,y+135,120)
			hits.append([r,"memory"+k])
		else:
			g.draw_rect(r,Color("181932a9"))
			txt("Lv.7  约会解锁",x,y+78,16,LIGHT,211,true)
		txt(LETTERS[k][8] if owned else name_of(k),x,y+166,17,GOLD,211,true)
		txt(state().get("date_"+k,"尚未赴约"),x,y+187,13,MUTED,211,true)

func voyage():
	var info=battle.plan()
	txt("潮汐远征",60,145,27,GOLD)
	txt("选择领队，战斗中点按右下角释放专属技。搭档同时在场，伤害提升 15%。",60,181,16,MUTED,875)
	for i in 8:
		var k=g.PLANT_ORDER[i]
		sprite(k,109+i*111,309,104)
		button("person"+k,name_of(k),57+i*111,318,103,40,k==rid)
	txt(battle.SKILLS[rid][0]+"    /    "+battle.SKILLS[rid][1],60,404,20,SEA,845)
	txt("羁绊搭档  "+name_of(battle.partner(rid))+"     ·     每三波选一次强化     ·     远征纪录  "+str(count("best"))+" 波",60,444,16,LIGHT)
	txt("今日  "+info[0]+"   ·   禁用 "+name_of(info[1])+"   ·   坚守 10 波   ·   "+("已完成" if state().get("won","")==day() else "首胜 5 贝壳"),60,490,16,GOLD,857)
	button("daily","每日挑战",57,526,219,55,true)
	button("rogue","无尽远征",294,526,218,55)
	button("boss","灯塔首领战",531,526,216,55)
	button("cut","演出  "+("开" if count("skip")==0 else "关"),765,526,175,55)

func journal():
	for i in 4:
		button("book"+str(i),["成长手册","敌人图鉴","角色图鉴","个人档案"][i],52+i*225,115,213,46,page_id==i)
	if page_id==0:
		var achievements=[["第一封回信",count("letters"),1],["海湾垂钓者",count("caught"),5],["百战守卫",count("kills"),100],["小屋全家福",memories(),8]]
		for i in 4:
			var row=achievements[i]
			txt(row[0],57,217+i*53,19,LIGHT)
			txt("已达成" if row[1]>=row[2] else str(row[1])+" / "+str(row[2]),268,217+i*53,17,SEA)
			g.rrect(Rect2(376,205+i*53,538,9),Color("323650"),4)
			g.rrect(Rect2(376,205+i*53,538*clampf(float(row[1])/row[2],0,1),9),SEA,4)
		txt("每日    回信 1 次 + 送便当 1 次     %d / 2"%(mini(count("today_mail"),1)+mini(count("today_gift"),1)),58,461)
		txt("每周    击败 80 名敌人     %d / 80"%count("weekly"),58,542)
		button("claimd","已领取" if count("d_claim") else "领取 2 贝壳",704,427,208,49)
		button("claimw","已领取" if count("w_claim") else "领取 6 贝壳",704,508,208,49)
	elif page_id==1:
		var keys=g.TD_ENEMY.keys()
		for k in g.ZOMBIES:
			if not k in keys: keys.append(k)
		for i in keys.size():
			var k=keys[i]
			var d=g.TD_ENEMY[k]
			txt(d.get("name",k),60,211+i*43,18,GOLD)
			txt("塔防生命 %d    速度 %d    抵达伤害 %d"%[d.hp,d.speed,d.dmg],288,211+i*43,17,LIGHT)
		txt("僵王博士   ·   生命低于 40% 后狂暴，留意空中的落点。",60,578,17,SEA)
	elif page_id==2:
		for i in 8:
			var k=g.PLANT_ORDER[i]
			button("profile"+k,name_of(k)+"  Lv."+str(g.affection_lv(k)),58,181+i*52,212,43)
			txt(g.PLANTS[k].persona+"     /     "+battle.SKILLS[k][0]+"     /     "+LETTERS[k][7],298,210+i*52,16,LIGHT,632)
	else:
		txt("指挥官    /    "+str(g.stats_wins)+" 胜",63,241,29,GOLD)
		txt("星湾累计游玩    %d 分钟      总击败    %d      回信    %d"%[int((count("seconds")+seconds)/60),count("kills"),count("letters")],63,308,19)
		txt("远征记录    %d 波      约会    %d / 8      持有贝壳    %d"%[count("best"),memories(),count("shell")],63,361,19)
		txt("全收集纪念称号    "+("潮汐见证者" if memories()==8 else "集齐 8 张约会卡后点亮"),63,416,19,SEA)
		txt("星湾日历中的生日为角色设定。",63,553,16,MUTED)

func memories():
	var n=0
	for k in LETTERS:
		if count("trip_"+k)>0: n+=1
	return n

func file_for(i):
	return "user://harbor_slot_%d.json"%i

func slots():
	txt("本地快照",57,146,26,GOLD)
	txt("备份好感、换装、星湾及 v4 存档中的设置。胜场和正在进行的对局不随快照恢复。",57,191,16,MUTED)
	for i in 3:
		var y=237+i*118
		txt("存档  0"+str(i+1),60,y+37,21,GOLD)
		txt("已有备份" if FileAccess.file_exists(file_for(i)) else "空白",205,y+37,18,MUTED)
		button("save"+str(i),"写入",478,y,192,56,true)
		button("read"+str(i),"读取",698,y,196,56)

func snapshot(i,write):
	if g.aff_boost_mode: return "请先退出体验模式"
	var p=file_for(i)
	if not FileAccess.file_exists(p) and FileAccess.file_exists(p+".old"):
		var backup=ProjectSettings.globalize_path(p)
		if DirAccess.rename_absolute(backup+".old",backup)!=OK: return "旧档恢复失败"
	if not write:
		if not FileAccess.file_exists(p): return "此槽为空"
		var result=g.import_save(FileAccess.get_file_as_string(p))
		if result=="ok":
			active_day=""
			return "已恢复快照"
		return result
	var f=FileAccess.open(p+".tmp",FileAccess.WRITE)
	if f==null: return "无法写入"
	var s=g.export_save()
	f.store_string(s)
	f.close()
	if FileAccess.get_file_as_string(p+".tmp")!=s: return "写入校验失败"
	var a=ProjectSettings.globalize_path(p)
	if FileAccess.file_exists(p) and DirAccess.rename_absolute(a,a+".old")!=OK: return "旧档备份失败"
	if DirAccess.rename_absolute(a+".tmp",a)!=OK:
		if FileAccess.file_exists(p+".old"): DirAccess.rename_absolute(a+".old",a)
		return "写入失败"
	if FileAccess.file_exists(p+".old"): DirAccess.remove_absolute(a+".old")
	return "快照已保存"

func perform(a):
	var i=int(a.right(1))
	if a.begins_with("tab"): open(TABS[i])
	elif a.begins_with("item"): slot=i
	elif a.begins_with("book"): page_id=i
	elif a.begins_with("room"):
		room=i
		placing=false
		hint=""
	elif a.begins_with("person") or a in ["prev","next"]:
		rid=a.substr(6) if a.begins_with("person") else g.PLANT_ORDER[(g.PLANT_ORDER.find(rid)+(7 if a=="prev" else 1))%8]
		add_person(rid)
		hint=g.PLANTS[rid].quote
		g.voice_stop()
	elif a.begins_with("profile"): go_detail(a.substr(7))
	elif a.begins_with("reply"):
		refresh_tasks()
		if state().get("mail_"+rid,"")!=day():
			change({"mail_"+rid:day(),"reply_"+rid:i,"alt_"+rid:1 if g.affection_lv(rid)>=5 and int(Time.get_unix_time_from_datetime_string(day()+"T00:00:00")/86400)%2==0 else 0,"letters":count("letters")+1,"today_mail":count("today_mail")+1,"shell":count("shell")+1},"信已寄出 · 贝壳 +1")
	elif a.begins_with("keep"):
		var fields={"trip_"+rid:i+1,"date_"+rid:day()}
		if count("trip_"+rid)==0: fields.shell=count("shell")+3
		if change(fields): memory()
	elif a.begins_with("memory"):
		rid=a.substr(6)
		memory()
	elif a.begins_with("save") or a.begins_with("read"):
		slot=i
		pending=a.left(4)
		modal="check"
	else:
		match a:
			"back": back()
			"furnish":
				placing=true
				slot=0
			"remove": change({"itemx"+str(slot):0})
			"ok":
				modal=""
				notify(snapshot(slot,pending=="save"))
			"start","visit","exp":
				rid=lead()
				open("远征" if a=="exp" else "小屋")
				if a=="visit": play_line(rid)
			"mail": open("来信")
			"detail": go_detail(rid)
			"pin":
				var k=g.profile_sel if g.detail_open else rid
				change({"lead":k,"login":"" if k!=lead() else state().get("login","")},"看板娘 · "+name_of(k))
			"login":
				var key=g.detail_ui.voice_playing_key
				if key=="" or not g.detail_state.is_voice_key_unlocked(g.profile_sel,key):
					notify("先播放一条已解锁的语音")
				elif state().get("login","")==key: change({"login":""},"登录语音已关闭")
				else: change({"lead":g.profile_sel,"login":key},"已设为看板及登录语音")
			"random":
				if g.detail_open:
					var arr=lines(g.profile_sel)
					if not arr.is_empty(): g.detail_ui.play_voice_entry(g.profile_sel,arr.pick_random())
					else: notify("暂无解锁语音")
				elif not play_line(rid): notify("请开启语音并解锁剧情")
			"view": show_full(g.profile_sel,g.detail_ui._effective_stage_outfit_id(g.profile_sel))
			"date":
				if g.affection_lv(rid)<7: notify("好感达到 Lv.7 后可赴约")
				else: modal="date"
			"gift":
				refresh_tasks()
				if count("meal")==0: notify("先去花园摘花或海边钓鱼，再到厨房做便当")
				elif state().get("gift_"+rid,"")==day(): notify("今天已经送过啦")
				elif change({"gift_"+rid:day(),"meal":count("meal")-1,"shell":count("shell")+2,"today_gift":count("today_gift")+1},"心情变好了 · 贝壳 +2"):
					hint=nick(rid)+"，我想把最好吃的那一口留给你。"
			"party":
				if day().right(5)!=LETTERS[rid][7]: notify("生日当天来小屋为她庆生")
				elif state().get("birthday_"+rid,"")!=day():
					if change({"birthday_"+rid:day(),"shell":count("shell")+8},"生日纪念 · 贝壳 +8"):
						hint="呼……愿望说出来就不灵了。明年也一起来吧。"
						play_line(rid)
				else: notify("已留下今年的生日回忆")
			"work":
				match room:
					0: modal="duo"
					1:
						var ing="fish" if count("fish")>0 else "flower"
						if count(ing)==0: notify("需要一条鱼或一朵花")
						else: change({ing:count(ing)-1,"meal":count("meal")+1},"做好了！便当 +1")
					2:
						if count("shell")<2: notify("更换需 2 枚贝壳，可通过回信获得")
						else: change({"deco":(count("deco")+1)%3,"shell":count("shell")-2},"换上了新灯饰")
					3:
						var now=int(Time.get_unix_time_from_system())
						if count("seed")==0: change({"seed":now},"已播种，10 秒后开花")
						elif now-count("seed")<10 and now>=count("seed"): notify("花还在长，稍等一下")
						else: change({"seed":0,"flower":count("flower")+1},"花朵 +1")
					4:
						go_detail(rid)
						g.story_list_open=true
						g.detail_tab="story"
					5:
						modal="fish"
						fish=0
			"catch":
				if absf(sin(fish*2.7)*320)<75 and fish>0.3: change({"fish":count("fish")+1,"caught":count("caught")+1},"钓到一条银鱼！")
				else: notify("鱼跑了，再试一次吧")
				modal=""
				fish=-1
			"duo": modal="duo"
			"nextduo": duo=(duo+1)%DUOS.size()
			"daily","boss","rogue": battle.start(a,rid)
			"cut": change({"skip":1-count("skip")})
			"claimd","claimw":
				refresh_tasks()
				var key="d_claim" if a=="claimd" else "w_claim"
				var ok=count("today_mail")*count("today_gift")>0 if a=="claimd" else count("weekly")>=80
				if count(key)>0: notify("已领取")
				elif ok: change({key:1,"shell":count("shell")+(2 if a=="claimd" else 6)},"已收到贝壳")
				else: notify("请先完成任务")

func memory():
	modal="memory"
	trip=["你在画纸背面写下日期，留了一小块空白给下一次。","你们并肩坐到灯塔亮起，谁也没有催对方回去。"][(count("trip_"+rid)-1)%2]

func menu_bg():
	if state().get("lead","")=="":
		return false
	portrait(lead())
	lights()
	return true
