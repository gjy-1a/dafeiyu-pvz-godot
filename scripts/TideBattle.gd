extends RefCounted
const SKILLS={
"deepseek":["深海鲸落","巨浪冲击全场，回收 75 阳光"],
"chatgpt":["白龙审判","贯穿敌人最密集的一行，重创首领"],
"claude":["琥珀时停","冻结敌军 4 秒，友方火力提升 6 秒"],
"gemini":["双星共鸣","8 秒内复制射手的每一枚子弹"],
"grok":["末日狂欢","随机轰炸 9 次，可连续命中"],
"glm":["月夜狼群","每一行的前两个目标遭到狼群追击"],
"qwen":["万象归一","治疗全队 300，阻挡啃咬 6 秒"],
"kimi":["永夜星河","全场流星伤害，减速 7 秒"]}
const BUFFS=[["锋芒","全队伤害 +18%"],["暖流","立即获得 175 阳光"],["潮生","新种植冷却缩短 18%"],["庇护","立刻全队回复 220"],["汐语","大招冷却缩短 15%"],["朝露","每次击败回收 4 阳光"]]
const ULT=Rect2(557,590,205,40)
const REPORT=Rect2(730,410,193,50)
var h
var g
var kind=""
var leader="deepseek"
var blocked=""
var saved=[]
var draft=[]
var draft_wave=0
var weather=0
var buffs=[0,0,0,0,0,0]
var cd=12.0
var show_t=0.0
var guard=0.0
var twin=0.0
var power=0.0
var wave=0
var ended=false
var report=false
var stats={}
var rng=RandomNumberGenerator.new()
var layout_rng=RandomNumberGenerator.new()
var flash=0.0
var lane=0
var cast_key=""
var kills=0
var phase=0
var one_day=""

func _init(parent):
	h=weakref(parent)
	g=parent.g

func partner(k):
	for pair in h.get_ref().DUOS:
		if k==pair[0]: return pair[1]
		if k==pair[1]: return pair[0]
	return ""

func plan():
	var a=abs(hash(h.get_ref().day()))
	return [["晴天 · 草地","海雾 · 水塘 · 敌速降低","热浪 · 草地 · 额外阳光"][a%3],g.PLANT_ORDER[1+(a/7)%7],a%3]

func start(mode,k):
	var ui=h.get_ref()
	ui.open("")
	saved=[g.level,g.map_type,g.gm_mode,g.game_speed]
	kind=mode
	leader=k
	g.level=2 if mode=="boss" else 5
	g.gm_mode=false
	g.game_speed=1
	g.reset_game()

func leave():
	if not saved.is_empty():
		g.level=saved[0]
		g.map_type=saved[1]
		g.gm_mode=saved[2]
		g.game_speed=saved[3]
		saved=[]
		g.voice_stop()
	kind=""
	report=false
	show_t=0
	draft.clear()

func reset():
	ended=false
	report=false
	stats={}
	kills=0
	cast_key=""
	wave=0
	draft_wave=0
	phase=0
	cd=12.0
	show_t=0
	twin=0
	guard=0
	power=0
	flash=0
	draft=[]
	buffs=[0,0,0,0,0,0]
	blocked=""
	weather=0
	if kind!="":
		g.voice_stop()
		var ui=h.get_ref()
		one_day=ui.day()
		if kind=="daily":
			var d=plan()
			blocked=d[1]
			weather=d[2]
			g.map_type="water" if weather==1 else "grass"
			rng.seed=hash(one_day)
			layout_rng.seed=hash("wave_"+one_day)
		else: rng.randomize()
		g.sun=300 if weather==2 else 225
		if g.endless!=null:
			g.endless.best={"time":ui.count("best_time"),"wave":ui.count("best")}
		g.banner_text=SKILLS[leader][0]+("  ·  禁用 "+ui.name_of(blocked) if blocked!="" else "  ·  领队就绪")
		g.banner_time=2.7

func blocking():
	return report or show_t>0 or not draft.is_empty()

func back():
	if report:
		report=false
		return true
	if show_t>0:
		show_t=0
		return true
	if not draft.is_empty():
		g.paused=not g.paused
		return true
	return false

func deployed(k):
	for p in g.plants:
		if p.key==k: return true
	return false

func damage(k,amount,hp):
	if amount<=0 or hp<=0: return amount
	var v=amount
	if kind!="":
		v*=1+buffs[0]*.18+(.40 if power>0 else 0.0)
		if k!="" and deployed(k) and deployed(partner(k)): v*=1.15
	var id=k if SKILLS.has(k) else "other"
	if not stats.has(id): stats[id]=[0.0,0,0.0]
	stats[id][0]+=minf(hp,v)
	if v>=hp:
		stats[id][1]+=1
		kills+=1
		if kind!="": g.sun+=4*buffs[5]
	return v

func heal(amount):
	var total=0
	for p in g.plants:
		var n=minf(amount,p.max_hp-p.hp)
		p.hp+=n
		total+=n
	if not stats.has(leader): stats[leader]=[0.0,0,0.0]
	stats[leader][2]+=total

func hit(z,n):
	g.damage_zombie(z,n,leader)
	g.burst(z.x,g.cell_cy(z.row)-40,Color("a8e9fc"),5,1.0)

func cast():
	if cd>0 or kind=="" or g.mode!="play" or blocking() or g.paused: return
	var targets=[]
	var ranks=[0,0,0,0,0]
	for z in g.zombies:
		if not z.dead:
			targets.append(z)
			ranks[z.row]+=1
	var has_boss=g.boss!=null and not g.boss.dead
	if targets.is_empty() and not has_boss and leader not in ["qwen","gemini"]:
		h.get_ref().notify("等待敌人出现")
		return
	cd=32.0*pow(.85,buffs[4])
	var ui=h.get_ref()
	if ui.count("skip")==0 and ui.motion(): show_t=1.5
	if ui.count("skip")==0: ui.play_line(leader)
	g.sfx("wave")
	flash=1.2
	lane=ranks.find(ranks.max())
	if ui.motion(): skill_effect()
	var boss_hit=0
	match leader:
		"deepseek":
			for z in targets: hit(z,310)
			g.sun+=75
			boss_hit=570
		"chatgpt":
			for z in targets:
				if z.row==lane: hit(z,1500)
			boss_hit=1650
		"claude":
			for z in targets: z.stop_t=4.0
			power=6
			if has_boss: g.boss.freeze_t=4
		"gemini": twin=8
		"grok":
			for j in 9:
				if targets.is_empty():
					boss_hit+=160
					continue
				var z=targets[rng.randi_range(0,targets.size()-1)]
				hit(z,210)
				if z.dead: targets.erase(z)
		"glm":
			targets.sort_custom(func(a,b): return a.x<b.x)
			var n=[0,0,0,0,0]
			for z in targets:
				if n[z.row]<2: hit(z,480)
				n[z.row]+=1
			boss_hit=680
		"qwen":
			heal(300)
			guard=6
		"kimi":
			for z in targets:
				hit(z,200)
				z.slow_t=7
			if has_boss: g.boss.slow_t=7
			boss_hit=410
	if has_boss and boss_hit>0:
		cast_key=leader
		g.damage_boss_direct(boss_hit)
		cast_key=""
	g.banner_text=SKILLS[leader][0]
	g.banner_time=1.6

func skill_effect():
	var colors={"deepseek":"74deff","chatgpt":"dab6ff","claude":"ffb768","glm":"a1bbfc","grok":"ff685d","gemini":"bc99ff","kimi":"ccbeff","qwen":"9cf6d8"}
	var c=Color(colors[leader])
	match leader:
		"chatgpt":
			for j in [-1,0,1]:
				g.spawn_vfx("beam",{"x1":80,"x2":1000,"y1":g.cell_cy(lane)+j*25,"y2":g.cell_cy(lane),"color":c,"width":23,"life":.8})
		"deepseek":
			for j in 5:
				g.spawn_vfx("ring",{"x":690,"y":g.cell_cy(j),"size":570,"color":c,"life":.8+j*.12})
		"claude","gemini":
			for i in 3:
				g.spawn_vfx("ring",{"x":500,"y":350,"size":900-i*110,"color":c,"life":1.55-i*.23})
			for i in 2:
				g.spawn_vfx("glowball",{"x":440+120*i,"y":290,"size":90,"color":c,"life":1.2})
		"glm":
			for j in 5:
				g.spawn_vfx("lightning",{"x1":70,"x2":942,"y1":g.cell_cy(j),"y2":g.cell_cy(j),"seed":1+j,"width":6,"life":.42+j*.1,"color":c})
		"grok","kimi":
			for j in 9:
				var x=175+j*90
				g.spawn_vfx("meteor",{"from_x":x+250,"from_y":-20,"x":x,"y":g.cell_cy((j*3)%5),"life":.74+j*.09,"spawn_at":j*.06,"size":85,"color":c})
		"qwen":
			for p in g.plants:
				g.spawn_vfx("shield",{"x":p.x,"y":p.y-40,"life":3.0,"size":135,"color":c})

func offer():
	var pool=range(6)
	for i in 3:
		var a=rng.randi_range(0,pool.size()-1)
		draft.append(pool.pop_at(a))

func choose(i):
	if i<0 or i>=draft.size(): return
	var b=draft[i]
	buffs[b]+=1
	if b==1: g.sun+=175
	if b==3: heal(220)
	if b==4: cd*=.85
	draft.clear()
	g.banner_text="获得强化 · "+BUFFS[b][0]
	g.banner_time=1.3

func tick(dt):
	if g.mode in ["win","lose"] and not ended:
		finish()
		return
	if kind=="" or g.mode!="play" or g.paused or report: return
	if show_t>0:
		show_t=maxf(0,show_t-dt)
		return
	if not draft.is_empty(): return
	var delta=dt*g.game_speed
	cd=maxf(0,cd-delta)
	guard=maxf(0,guard-delta)
	power=maxf(0,power-delta)
	twin=maxf(0,twin-delta)
	flash=maxf(0,flash-dt)
	if kind=="boss":
		if g.boss!=null and not g.boss.dead and phase<2 and g.boss.hp/g.boss.max_hp<(.7 if phase==0 else .4):
			phase+=1
			offer()
	elif g.endless!=null:
		wave=int(g.endless.wave)
		if kind=="daily" and wave>=10 and g.zombies.is_empty():
			g.mode="win"
			finish()
			return
		if wave>=draft_wave+3:
			draft_wave=wave
			offer()

func finish():
	if ended: return
	ended=true
	var ui=h.get_ref()
	if g.selftest_mode or g.gm_mode or g.aff_boost_mode: return
	ui.refresh_tasks()
	var fields={"weekly":ui.count("weekly")+kills,"kills":ui.count("kills")+kills}
	if kind=="rogue" and wave>=ui.count("best"):
		fields.best=wave
		fields.best_time=maxi(int(g.game_time),ui.count("best_time")) if wave==ui.count("best") else int(g.game_time)
	if kind=="daily" and g.mode=="win" and one_day==ui.day() and ui.state().get("won","")!=one_day:
		fields.won=one_day
		fields.shell=ui.count("shell")+5
	ui.change(fields,"挑战首胜 · 贝壳 +5" if fields.has("won") else "")

func tap(p):
	if g.mode=="menu": return false
	if report:
		report=false
		return true
	if show_t>0:
		show_t=0
		return true
	if (g.mode!="play" or g.paused) and REPORT.has_point(p):
		report=true
		return true
	if g.paused: return false
	if not draft.is_empty():
		for i in 3:
			if Rect2(78+i*288,215,266,214).has_point(p): choose(i)
		return true
	if kind!="" and g.mode=="play" and ULT.has_point(p):
		cast()
		return true
	return false

func draw():
	var ui=h.get_ref()
	if g.mode=="menu": return
	if g.mode!="play" or g.paused:
		ui.button("","本局战报",730,410,193,50,true)
	elif kind!="":
		if weather==1: g.draw_rect(Rect2(0,85,1000,495),Color("cdf2fa15"))
		if blocked!="":
			var x=g.CARD_START+g.PLANT_ORDER.find(blocked)*(g.CARD_W+g.CARD_GAP)
			ui.box(Rect2(x,8,74,60))
			ui.txt("禁用",x,45,16,ui.GOLD,74,true)
		var wave_title="第 %d 波"%wave+(" / 10" if kind=="daily" else "") if kind!="boss" else "首领战  %d / 3"%(phase+1)
		ui.box(Rect2(300,590,244,40))
		ui.txt(wave_title+"   ·   "+ui.name_of(leader),302,616,16,ui.SEA,240,true)
		if guard>0: g.draw_rect(Rect2(103,92,890,490),Color("49fbc780"),false,7)
		if flash>0 and ui.motion() and leader in ["chatgpt","deepseek"]:
			var pos=(1.2-flash)*1000
			if leader=="chatgpt":
				g.draw_line(Vector2(0,g.cell_cy(lane)),Vector2(1000,g.cell_cy(lane)),Color(.75,.87,1,minf(1,flash)),16)
			else:
				for j in 5: g.draw_circle(Vector2(pos-j*32,g.cell_cy(j)),24,Color(.7,.97,1,minf(.55,flash)))
		var text=SKILLS[leader][0]+("  %ds"%ceili(cd) if cd>0 else "  释放")
		ui.button("",text,557,590,205,40,cd<=0)
		if not draft.is_empty():
			g.draw_rect(ui.FULL,Color("101329c9"))
			ui.txt("潮汐馈赠    /    选择一项强化",0,160,29,ui.LIGHT,1000,true)
			for i in 3:
				var x=78+i*288
				ui.box(Rect2(x,215,266,214),Color("242848"))
				ui.txt("0"+str(i+1),x+27,262,18,ui.SEA)
				ui.txt(BUFFS[draft[i]][0],x+27,324,28,ui.GOLD)
				ui.txt(BUFFS[draft[i]][1],x+27,384,17,ui.LIGHT,222)
			ui.txt("战斗已暂停    ·    强化仅在本局生效",0,501,16,ui.MUTED,1000,true)
		if show_t>0:
			ui.portrait(leader)
			g._draw_vgrad_rect(Rect2(0,260,1000,380),Color("14172b00"),Color("14172bff"))
			ui.lights()
			ui.txt(ui.name_of(leader),61,468,23,ui.SEA)
			ui.txt(SKILLS[leader][0],60+show_t*12,536,49,ui.GOLD)
			ui.txt("轻触跳过",842,592,16)
	if report:
		g.draw_rect(ui.FULL,Color("101329cc"))
		ui.box(Rect2(116,42,768,554))
		ui.txt("本局战报     /     "+str(int(g.game_time))+" 秒",159,101,27,ui.GOLD)
		ui.txt("有效伤害",450,151,16,ui.MUTED)
		ui.txt("击败",615,151,16,ui.MUTED)
		ui.txt("治疗",735,151,16,ui.MUTED)
		var ids=stats.keys()
		ids.sort_custom(func(a,b): return stats[a][0]>stats[b][0])
		var best=""
		for id in ids:
			if id!="other" and stats[id][0]>0:
				best=id
				break
		for i in ids.size():
			var k=ids[i]
			var y=192+39*i
			var row=stats[k]
			ui.txt(("守卫 / 其他" if k=="other" else ui.name_of(k))+("   MVP" if k==best else ""),159,y,18,ui.SEA if i==0 else ui.LIGHT)
			for j in 3: ui.txt(str(roundi(row[j])),[450,615,735][j],y,18)
		ui.txt("只计实际扣血和有效治疗   ·   轻触返回",159,565,15,ui.MUTED)
