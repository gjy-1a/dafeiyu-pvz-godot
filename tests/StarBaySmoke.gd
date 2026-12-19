extends SceneTree
var g
var h
var b
var checks=0
var bad=0
func verify(test,label):
	checks+=1
	if not test:
		print("FAIL ",label)
		bad+=1

func _initialize():
	if FileAccess.file_exists("user://affection.cfg") or not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		printerr("Smoke test requires a fresh isolated /tmp/ data directory")
		quit(2)
		return
	run.call_deferred()

func waitui():
	g.queue_redraw()
	await process_frame
	await process_frame

func touch(x,y,down=true,idx=0):
	var e=InputEventScreenTouch.new()
	e.index=idx
	e.position=Vector2(x,y)+g.position
	e.pressed=down
	g._input(e)

func run():
	g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.intro=null
	h=g.harbor
	b=h.battle
	await waitui()
	print("view ",g.get_viewport_rect()," pos ",g.position," hits ",h.hits.size()," activeDay ",h.active_day)
	touch(80,42)
	await waitui()
	verify(h.page=="小屋","enter via touch")
	for i in 6:
		h.open("小屋")
		h.perform("room"+str(i))
		await waitui()
		verify(h.room==i and h.room_bg(i)!=null,"background"+str(i))
		h.perform("tab"+str(i))
		await waitui()
		verify(h.hits.size()>5,"draw page"+str(i))
		if i==4:
			for j in 4:
				h.perform("book"+str(j))
				await waitui()
	h.open("小屋")
	h.perform("room3")
	h.perform("work")
	verify(h.count("seed")>0,"plant")
	h.change({"seed":1})
	h.perform("work")
	verify(h.count("flower")==1,"flower")
	h.perform("room1")
	h.perform("work")
	verify(h.count("meal")==1,"cook")
	h.perform("gift")
	verify(h.count("meal")==0 and h.count("shell")==2,"gift")
	h.perform("room5")
	h.perform("work")
	await waitui()
	h.fish=PI/2.7
	h.perform("catch")
	verify(h.count("fish")==1,"fish")
	h.perform("room2")
	h.perform("work")
	await waitui()
	verify(h.count("deco")==1,"deco")
	h.open("来信")
	for k in g.PLANT_ORDER:
		h.perform("person"+k)
		h.perform("reply0")
		h.perform("reply1")
		verify(h.count("reply_"+k)==0 and h.state().get("mail_"+k)==h.day(),"letter "+k)
		h.perform("pin")
		verify(h.lead()==k,"pin "+k)
		await waitui()
	verify(h.count("letters")==8,"letter idempotent")
	var earlier=h.count("shell")
	h.perform("claimd")
	h.perform("claimd")
	verify(h.count("shell")==earlier+2,"task")
	h.perform("duo")
	await waitui()
	h.back()
	h.perform("date")
	verify(h.modal=="","locked date")
	var saved=g.export_save()
	g.aff_boost_mode=true
	g.affection.pts[h.rid]=4200
	h.perform("date")
	await waitui()
	h.perform("keep0")
	verify(h.count("trip_"+h.rid)==1,"trial date")
	h.back()
	g.aff_boost_mode=false
	g.affection.pts[h.rid]=0
	verify(h.count("trip_"+h.rid)==0,"trial isolated")
	g.detail_state.force_save_fail=true
	verify(not h.change({"shell":8888}) and h.count("shell")!=8888,"rollback")
	g.detail_state.force_save_fail=false
	h.open("存档")
	var sh=h.count("shell")
	verify(h.snapshot(0,true)=="快照已保存","slot save")
	h.change({"shell":12})
	verify(h.snapshot(0,false)=="已恢复快照" and sh==h.count("shell"),"slot load")
	var corrupt=JSON.parse_string(saved)
	corrupt.detail.meta.bay.shell="wrong"
	verify(g.import_save(JSON.stringify(corrupt))!="ok" and sh==h.count("shell"),"invalid import")
	corrupt.detail.meta.erase("bay")
	verify(g.import_save(JSON.stringify(corrupt))=="ok" and not h.state().has("shell"),"old version")
	verify(g.import_save(saved)=="ok" and h.count("shell")==sh,"new import")
	g.load_affection()
	verify(h.count("shell")==sh,"disk")
	h.open("小屋")
	h.rid="kimi"
	h.go_detail(h.rid)
	await waitui()
	touch(250,72)
	await waitui()
	verify(h.preview=="kimi","view")
	touch(350,240)
	touch(460,240,true,1)
	var drag=InputEventScreenDrag.new()
	drag.index=1
	drag.position=Vector2(700,240)+g.position
	g._input(drag)
	verify(h.zoom>1.5,"pinch")
	touch(700,240,false,1)
	touch(350,240,false)
	touch(450,300)
	touch(450,300,false)
	verify(h.preview=="","leave")
	await waitui()
	touch(560,300)
	touch(280,290,false)
	verify(g.profile_sel!="kimi","swipe")
	g.close_detail()
	g.profile_open=false
	h.open("")
	g.back_to_menu()
	for k in g.PLANT_ORDER:
		b.start("boss",k)
		for i in 5: g.spawn_zombie("bucket",0)
		b.cd=0
		g.try_plant("qwen",0,1)
		g.plants[0].hp=22
		b.cast()
		var pass_skill=false
		match k:
			"claude":pass_skill=g.boss.freeze_t>0 and b.power>0
			"gemini":pass_skill=b.twin>0
			"qwen":pass_skill=b.guard>0 and g.plants[0].hp>22
			"kimi":pass_skill=g.zombies[0].slow_t>0
			_:pass_skill=b.stats.has(k) and b.stats[k][0]>0
		verify(pass_skill and b.cd>0,"skill "+k)
		await waitui()
		b.show_t=0
		g.boss.hp=8000
		b.tick(.1)
		verify(b.draft.size()==3,"boss offer "+k)
		b.choose(0)
		g.back_to_menu()
	var lv=g.level
	var m=g.map_type
	b.start("rogue","kimi")
	g.endless.wave=3
	b.tick(.1)
	var sec=g.game_time
	await waitui()
	verify(g.game_time==sec and b.draft.size()==3,"draft pauses")
	touch(181,278)
	verify(b.draft.is_empty(),"draft touch")
	g.back_to_menu()
	verify(g.level==lv and g.map_type==m and b.kind=="","return to level")
	b.start("daily","grok")
	verify(not g.can_afford(b.blocked),"ban")
	var n=h.count("shell")
	g.endless.wave=10
	b.draft_wave=9
	b.tick(.2)
	await waitui()
	verify(g.mode=="win" and h.count("shell")==n+5,"daily win")
	touch(780,436)
	await waitui()
	verify(b.report,"report")
	g.handle_escape()
	g.reset_game()
	g.endless.wave=10
	b.tick(.2)
	verify(h.count("shell")==n+5,"daily no repeat")
	g.back_to_menu()
	h.open("小屋")
	h.room=2
	await waitui()
	touch(880,85)
	await waitui()
	verify(h.placing,"decoration edit")
	touch(320,332)
	await waitui()
	verify(h.count("itemx0")==320 and h.count("itemy0")==332,"item placed")
	g.handle_escape()
	verify(not h.placing and h.page=="小屋","end edit")
	h.perform("detail")
	await waitui()
	g.close_detail()
	verify(h.page=="小屋" and not g.profile_open,"detail returns to cottage")
	h.perform("tab2")
	await waitui()
	h.open("")
	g.affection.pts.kimi=4500
	h.go_detail("kimi")
	g.detail_tab="voice"
	await waitui()
	g.detail_ui.voice_playing_key=h.lines("kimi")[0].key
	h.perform("login")
	verify(h.state().login.begins_with("kimi/"),"login voice")
	g.detail_tab="dress"
	for role in g.PLANT_ORDER:
		g.profile_sel=role
		g.detail_ui.on_switch_role(role)
		for oid in ["default","daily","formal"]:
			g.detail_ui.dress_preview_id=oid
			await waitui()
			h.perform("view")
			await waitui()
			verify(h.preview==role and h.option==oid,"outfit "+role+oid)
			h.back()
	g.close_detail()
	g.profile_open=false
	for ratio in [Vector2(1600,900),Vector2(2400,1080),Vector2(1000,640)]:
		var view=ratio*(640.0/ratio.y)
		var center=(view-Vector2(1000,640))/2
		var logical=Vector2(755,610)
		verify(g.screen_to_game(center+logical,view).distance_to(logical)<0.1,"wide")
	var original_day=h.day()
	g.detail_state.date_override="2031-06-10"
	h.refresh_tasks()
	verify(h.day()=="2031-06-10" and h.count("weekly")==0 and h.count("d_claim")==0,"calendar")
	g.detail_state.date_override="2031-06-09"
	verify(h.day()=="2031-06-10","rollback guard")
	b.start("daily","gemini")
	var seeds=[]
	for i in 5:
		g.spawn_zombie("normal",0)
		seeds.append(g.zombies[-1].row)
	g.reset_game()
	for i in 5:
		g.spawn_zombie("normal",0)
		verify(g.zombies[-1].row==seeds[i],"same daily")
	g.reset_game()
	var shooter="qwen" if b.blocked!="qwen" else "kimi"
	g.sun=30000
	for y in 5:
		for x in 4:
			g.cooldowns={}
			g.try_plant(shooter,y,x)
	var offered=0
	for frame in 4500:
		if g.mode!="play": break
		b.tick(.05)
		if not b.draft.is_empty():
			offered+=1
			b.choose(1)
		if not b.blocking(): g.update_game(.05)
	b.tick(.05)
	print("Daily simulation ",g.mode," waves ",g.endless.wave," kills ",b.kills," choices ",offered)
	verify(g.mode=="win" and g.endless.wave==10 and b.kills>0 and offered==3,"full daily")
	g.back_to_menu()
	b.start("boss","chatgpt")
	g.try_plant("qwen",1,1)
	g.update_game(.12)
	verify(g.projectiles.size()>0,"boss targeting")
	g.paused=true
	h.background(true)
	verify(g.paused,"pause background")
	h.background(false)
	g.back_to_menu()
	print("CHECKS ",checks," FAILED ",bad)
	g._quit_cleanly(1 if bad else 0)
