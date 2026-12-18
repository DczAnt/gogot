extends Node2D

# 世界侧牧区：规则网格划分(参考小区)+网格道路+围栏闭合+内景+标识牌+羊群同步
var W := 300.0
var H := 220.0
const T := 32
var CENTER := Vector2(3840, 2880)
var COLS := 3
var ROAD := 40
func _sx() -> float:
	return W + ROAD
func _sy() -> float:
	return H + ROAD
const PATH := Vector2i(1, 1)
# 品阶路面图块：C土路 B石板 A砖路 S大理石（图集第4行）
const ROAD_COORDS := [Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)]
const TIER_FENCE := ["fence_wood", "fence_wood", "fence_stone", "fence_iron"]
const TIER_TINT := [Color(0.7, 0.6, 0.2, 0.22), Color(0.3, 0.6, 0.2, 0.18), Color(0.2, 0.7, 0.2, 0.28), Color(0.1, 0.8, 0.3, 0.34)]
const TIER_LETTER := ["C", "B", "A", "S"]
const CAP := [5, 8, 12, 16]
# 每品阶5个品种贴图（素材到位自动生效）
const BREED_TEX := {
	0: ["sheep_c1","sheep_c2","sheep_c3","sheep_c4","sheep_c5","sheep_c6","sheep_c7","sheep_c8","sheep_c9","sheep_c10","sheep_c11","sheep_c12","sheep_c13","sheep_c14","sheep_c15","sheep_c16"],
	1: ["sheep_b1","sheep_b2","sheep_b3","sheep_b4","sheep_b5","sheep_b6","sheep_b7","sheep_b8","sheep_b9","sheep_b10","sheep_b11","sheep_b12","sheep_b13","sheep_b14","sheep_b15","sheep_b16"],
	2: ["sheep_a1","sheep_a2","sheep_a3","sheep_a4","sheep_a5","sheep_a6","sheep_a7","sheep_a8","sheep_a9","sheep_a10","sheep_a11","sheep_a12","sheep_a13","sheep_a14","sheep_a15","sheep_a16"],
	3: ["sheep_s1","sheep_s2","sheep_s3","sheep_s4","sheep_s5","sheep_s6","sheep_s7","sheep_s8","sheep_s9","sheep_s10","sheep_s11","sheep_s12","sheep_s13","sheep_s14","sheep_s15","sheep_s16"],
}

var containers: Array = []
var rects: Array = []
var exp_pastures: Array = []
var exp_roads: Array = []
var exp_props: Array = []
var exp_fences: Array = []
var exp_enclosures: Array = []
var enc_gray: Array = []
var exp_mode := false
var sheep_root: Node2D
var sheep_nodes: Array = []
var enc_counts: Array = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	_load_layout()
	print("LAYOUT exp pastures=", exp_pastures.size(), " fences=", exp_fences.size(), " roads=", exp_roads.size(), " props=", exp_props.size())
	z_index = 50
	rng.seed = 42
	enc_counts = []
	for i in range(exp_enclosures.size()):
		enc_counts.append(0)
	sheep_root = Node2D.new()
	sheep_root.name = "SheepRoot"
	sheep_root.z_index = 2
	add_child(sheep_root)
	Economy.pasture_added.connect(_on_added)
	Economy.pasture_upgraded.connect(_on_upgraded)
	Economy.state_loaded.connect(_respawn_all)
	Economy.day_passed.connect(func(_d): _sync_sheep())
	Economy.money_changed.connect(func(_m): _sync_sheep())
	Economy.pasture_added.connect(func(_i, _t): _update_gray())
	Economy.state_loaded.connect(_update_gray)
	_build_gray()
	if exp_pastures.size() > 0 or exp_fences.size() > 0:
		exp_mode = true
		for i in range(exp_pastures.size()):
			var p = exp_pastures[i]
			_spawn(i, int(p.get("tier", 0)), float(p.x), float(p.y))
		_exp_roads()
		_exp_props()
		_exp_fences()
		_exp_signs()
		_paint_gap_roads()
		_exp_decor()
		_exp_ws()
	else:
		_paint_roads()
		for i in range(Economy.pasture_tiers.size()):
			_spawn(i, int(Economy.pasture_tiers[i]))
	_sync_sheep()

func _on_added(idx: int, tier: int) -> void:
	if exp_mode:
		# 布局模式：买地=认领下一个围栏圈，去灰+聚焦，不画游离旧式牧场
		_update_gray()
		center_on(idx)
		_sync_sheep()
		return
	_paint_roads()
	_spawn(idx, tier)
	_sync_sheep()

func _reset_sheep() -> void:
	for s in sheep_nodes:
		if s != null:
			s.queue_free()
	sheep_nodes.clear()
	for i in range(enc_counts.size()):
		enc_counts[i] = 0
	_sync_sheep()

func _on_upgraded(idx: int, tier: int) -> void:
	_remove(idx)
	_spawn(idx, tier)

func _remove(idx: int) -> void:
	if idx >= 0 and idx < containers.size() and containers[idx] != null:
		containers[idx].queue_free()
		containers[idx] = null
	if idx >= 0 and idx < rects.size():
		rects[idx] = null

func _origin(rows: int) -> Vector2:
	var gw := COLS * _sx() - ROAD
	var gh := rows * _sy() - ROAD
	return Vector2(CENTER.x - gw / 2.0, CENTER.y - gh / 2.0)

func _rows() -> int:
	return max(1, int(ceil(float(Economy.pasture_tiers.size()) / COLS)))

func _slot(idx: int) -> Vector2:
	var o := _origin(_rows())
	var c := idx % COLS
	var r := int(floor(float(idx) / COLS))
	return Vector2(o.x + c * _sx(), o.y + r * _sy())

func _spawn(idx: int, tier: int, ox: float = -1, oy: float = -1) -> void:
	while containers.size() <= idx:
		containers.append(null)
		rects.append(null)
	if containers[idx] != null:
		containers[idx].queue_free()
	var slot: Vector2 = _slot(idx)
	var x := ox if ox >= 0.0 else slot.x
	var y := oy if oy >= 0.0 else slot.y
	var cont := Node2D.new()
	cont.name = "Pasture_%d" % idx
	add_child(cont)
	containers[idx] = cont
	rects[idx] = {"x": x, "y": y}
	_paint(x, y)
	_expand_cam(x, y)
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([Vector2(x, y), Vector2(x + W, y), Vector2(x + W, y + H), Vector2(x, y + H)])
	poly.color = TIER_TINT[clampi(tier, 0, TIER_TINT.size() - 1)]
	cont.add_child(poly)
	_props(cont, x, y, tier)
	# 围栏：分品阶整圈单张贴图(缩放不拼接)
	var ring_name := "fence_ring"
	if tier == 2:
		ring_name = "fence_ring_stone"
	elif tier >= 3:
		ring_name = "fence_ring_iron"
	var ring_path := "res://assets/props/%s.png" % ring_name
	if not exp_mode and ResourceLoader.exists(ring_path):
		var rtex := load(ring_path)
		var rs := Sprite2D.new()
		rs.texture = rtex
		rs.centered = true
		rs.position = Vector2(x + W / 2, y + H / 2)
		rs.scale = Vector2(W / rtex.get_width(), H / rtex.get_height())
		cont.add_child(rs)
	elif not exp_mode:
		var tex := load("res://assets/props/%s.png" % TIER_FENCE[clampi(tier, 0, TIER_FENCE.size() - 1)])
		var fx := x
		while fx <= x + W:
			_fence(cont, fx, y, tex, 0.0)
			_fence(cont, fx, y + H, tex, 0.0)
			fx += T
		var fy := y
		while fy <= y + H:
			_fence(cont, x, fy, tex, PI / 2)
			_fence(cont, x + W, fy, tex, PI / 2)
			fy += T
	var gate := Sprite2D.new()
	gate.texture = load("res://assets/props/gate.png")
	gate.position = Vector2(x + W / 2, y + H)
	cont.add_child(gate)
	var sign_spr := Sprite2D.new()
	sign_spr.texture = load("res://assets/props/sign_board.png")
	sign_spr.centered = true
	sign_spr.position = Vector2(x + 44, y + 10)
	sign_spr.scale = Vector2(0.6, 0.6)
	cont.add_child(sign_spr)
	_sign_label(cont, x + 44, y + 10, tier)
	var area := Area2D.new()
	var col := CollisionShape2D.new()
	var rshape := RectangleShape2D.new()
	rshape.size = Vector2(W, H)
	col.shape = rshape
	col.position = Vector2(x + W / 2, y + H / 2)
	area.add_child(col)
	area.input_pickable = true
	var captured := idx
	area.input_event.connect(func(_c, _e, _s): _on_pasture_click(captured))
	cont.add_child(area)

func _fence(cont: Node2D, px: float, py: float, tex: Texture2D, rot: float) -> void:
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.position = Vector2(px, py)
	spr.rotation = rot
	spr.centered = true
	cont.add_child(spr)

func _sign_label(cont: Node2D, x: float, y: float, tier: int) -> void:
	var l := Label.new()
	l.text = "%s  容量%d" % [TIER_LETTER[clampi(tier, 0, 3)], CAP[clampi(tier, 0, 3)]]
	l.add_theme_font_override("font", load("res://assets/fonts/kuaile.ttf"))
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(0.2, 0.12, 0.05))
	l.position = Vector2(x - 30, y - 12)
	cont.add_child(l)

func _props(cont: Node2D, x: float, y: float, tier: int) -> void:
	var water := Sprite2D.new()
	water.texture = load("res://assets/props/water_trough.png")
	water.position = Vector2(x + W * 0.75, y + H * 0.3)
	water.scale = Vector2(0.5, 0.5)
	cont.add_child(water)
	if tier >= 2:
		var barn := Sprite2D.new()
		barn.texture = load("res://assets/props/barn.png")
		barn.position = Vector2(x + W * 0.25, y + H * 0.3)
		cont.add_child(barn)
	if tier >= 1:
		var hay := Sprite2D.new()
		hay.texture = load("res://assets/props/hay_shed.png")
		hay.position = Vector2(x + W * 0.7, y + H * 0.75)
		cont.add_child(hay)
	var trees := 1 + tier
	for i in range(trees):
		_tree(cont, x + 30 + i * 45, y + H - 30 - (i % 2) * 20)
	var flowers := 2 + tier * 2
	for i in range(flowers):
		_flower(cont, x + 20 + (i * 37) % int(W - 40), y + 20 + (i * 53) % int(H - 40))

func _tree(cont: Node2D, x: float, y: float) -> void:
	var t := Sprite2D.new()
	t.texture = load("res://assets/props/tree_pixel.png")
	t.position = Vector2(x, y - 20)
	t.scale = Vector2(0.9, 0.9)
	cont.add_child(t)

func _flower(cont: Node2D, x: float, y: float) -> void:
	var f := Sprite2D.new()
	f.texture = load("res://assets/props/flower_pixel.png")
	f.position = Vector2(x, y)
	f.scale = Vector2(0.9, 0.9)
	cont.add_child(f)

# 网格道路：列之间纵向、行之间横向，规则如小区路网
func _paint_roads() -> void:
	var n := Economy.pasture_tiers.size()
	if n <= 0:
		return
	var world := get_parent()
	if world == null:
		return
	var ground = world.get_node_or_null("Ground")
	if ground == null:
		return
	var rows := _rows()
	var o := _origin(rows)
	var gw := COLS * _sx() - ROAD
	var gh := rows * _sy() - ROAD
	for c in range(1, COLS):
		_road_col(ground, o.x + c * _sx() - ROAD, o.y - T, gh + 2 * T)
	for r in range(1, rows):
		_road_row(ground, o.y + r * _sy() - ROAD, o.x - T, gw + 2 * T)

func _road_col(ground, px: float, y0: float, h: float) -> void:
	var tx := int(px / T)
	var ty0 := int(y0 / T)
	var ty1 := int((y0 + h) / T)
	for yy in range(ty0, ty1 + 1):
		ground.set_cell(Vector2i(tx, yy), 0, PATH)
		ground.set_cell(Vector2i(tx + 1, yy), 0, PATH)

func _road_row(ground, py: float, x0: float, w: float) -> void:
	var ty := int(py / T)
	var tx0 := int(x0 / T)
	var tx1 := int((x0 + w) / T)
	for xx in range(tx0, tx1 + 1):
		ground.set_cell(Vector2i(xx, ty), 0, PATH)
		ground.set_cell(Vector2i(xx, ty + 1), 0, PATH)

func _exp_roads() -> void:
	var world := get_parent()
	if world == null:
		return
	var ground = world.get_node_or_null("Ground")
	if ground == null:
		return
	for r in exp_roads:
		var x0 := int(float(r.x) / T)
		var y0 := int(float(r.y) / T)
		var x1 := int((float(r.x) + float(r.w)) / T)
		var y1 := int((float(r.y) + float(r.h)) / T)
		for xx in range(x0, x1 + 1):
			for yy in range(y0, y1 + 1):
				ground.set_cell(Vector2i(xx, yy), 0, PATH)

const PROP_TEX := {"well": "water_trough", "barn": "barn", "tree": "tree_pixel", "flower": "flower_pixel", "sign": "sign_board"}

func _exp_props() -> void:
	var root := Node2D.new()
	root.name = "EditorProps"
	add_child(root)
	for p in exp_props:
		var key: String = str(p.get("t", "well"))
		if not PROP_TEX.has(key):
			continue
		var s := Sprite2D.new()
		s.texture = load("res://assets/props/%s.png" % PROP_TEX[key])
		s.position = Vector2(float(p.x), float(p.y))
		s.scale = Vector2(0.6, 0.6)
		root.add_child(s)

func _exp_fences() -> void:
	var minx := 1e9
	var miny := 1e9
	var maxx := -1e9
	var maxy := -1e9
	for f in exp_fences:
		var vert := str(f.get("o", "h")) == "v"
		var s := Sprite2D.new()
		s.texture = load("res://assets/props/fence_wood.png")
		# 坐标为左上角，加半格偏移使其正确衔接成矩形
		if vert:
			s.position = Vector2(float(f.x) + 16, float(f.y) + 50)
		else:
			s.position = Vector2(float(f.x) + 50, float(f.y) + 16)
		if vert:
			s.rotation = PI / 2
		var tw := s.texture.get_width()
		s.scale = Vector2(100.0 / tw, 1.0)
		add_child(s)
		minx = minf(minx, float(f.x))
		miny = minf(miny, float(f.y))
		maxx = maxf(maxx, float(f.x) + 64)
		maxy = maxf(maxy, float(f.y) + 64)
	var world := get_parent()
	var cam_t := Vector2((minx + maxx) / 2, (miny + maxy) / 2)
	if exp_enclosures.size() > 0:
		var e0 = exp_enclosures[0]
		cam_t = Vector2(float(e0.x) + 200, float(e0.y) + 100) + VIEW_OFF
	if world != null:
		var tm := get_tree().create_timer(0.2)
		tm.timeout.connect(func():
			var w2 = get_parent()
			var cm = w2.get_node_or_null("Cam") if w2 != null else null
			if cm != null:
				cm.call("center_on", cam_t))
	print("FENCES placed, pastures children=", get_child_count())

func _tier_of(row: int, col: int) -> int:
	var i := row * 17 + col
	if i >= 0 and i < exp_enclosures.size():
		var t: int = "CBAS".find(str(exp_enclosures[i].get("tier", "C")))
		return maxi(0, t)
	return 0

# 围栏间隔铺路面，材质随品阶
func _paint_gap_roads() -> void:
	var world := get_parent()
	if world == null:
		return
	var ground = world.get_node_or_null("Ground")
	if ground == null:
		return
	# 纵向间隔（左侧圈品阶）
	for c in range(1, 17):
		var tx := int((c * 432 - 32) / 32)
		for ty in range(0, 180):
			var ti := _tier_of(int(ty) / 232, c - 1)
			ground.set_cell(Vector2i(tx, ty), 0, ROAD_COORDS[ti])
			ground.set_cell(Vector2i(tx + 1, ty), 0, ROAD_COORDS[ti])
	# 横向间隔（上方圈品阶）
	for r in range(1, 24):
		var ty2 := int((r * 232 - 32) / 32)
		for tx2 in range(0, 240):
			var ti2 := _tier_of(r - 1, int((tx2 * 32) / 432))
			ground.set_cell(Vector2i(tx2, ty2), 0, ROAD_COORDS[ti2])
			ground.set_cell(Vector2i(tx2, ty2 + 1), 0, ROAD_COORDS[ti2])

func _exp_decor() -> void:
	# 每圈内按品阶随机点缀 草/花/丛/树
	var counts := [[6, 4, 1, 0], [6, 5, 2, 1], [8, 6, 3, 2], [10, 8, 4, 3]]
	print("DECOR run enc=", exp_enclosures.size())
	for e in exp_enclosures:
		var ti: int = "CBAS".find(str(e.get("tier", "C")))
		if ti < 0:
			ti = 0
		var x := float(e.x)
		var y := float(e.y)
		var c = counts[ti]
		for k in range(int(c[0])):
			_add_grass(x, y)
		for k in range(int(c[1])):
			_add_flower(x, y)
		for k in range(int(c[2])):
			_add_bush(x, y)
		for k in range(int(c[3])):
			_add_tree(x, y)
	print("DECOR children=", get_child_count())

func _rpos(x: float, y: float) -> Vector2:
	return Vector2(x + 20 + rng.randf() * 360, y + 35 + rng.randf() * 150)

func _rs() -> float:
	var arr := [1.0, 0.8, 0.6, 0.45]
	return arr[rng.randi() % arr.size()]

func _add_tree(x: float, y: float) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/props/decor_tree.png")
	s.position = _rpos(x, y)
	var tsc := _rs()
	s.scale = Vector2(tsc, tsc)
	add_child(s)

func _add_flower(x: float, y: float) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/props/decor_flower.png")
	s.position = _rpos(x, y)
	var fsc := _rs()
	s.scale = Vector2(fsc, fsc)
	add_child(s)

func _add_bush(x: float, y: float) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/props/decor_bush.png")
	s.position = _rpos(x, y)
	var bsc := _rs()
	s.scale = Vector2(bsc, bsc)
	add_child(s)

func _add_grass(x: float, y: float) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/props/decor_grass.png")
	s.position = _rpos(x, y)
	var gsc := _rs()
	s.scale = Vector2(gsc, gsc)
	add_child(s)

func _exp_ws() -> void:
	for e in exp_enclosures:
		var ti: int = "CBAS".find(str(e.get("tier", "C")))
		if ti < 0:
			ti = 0
		var t: String = "cbas"[ti]
		var wp := "res://assets/props/water_%s.png" % t
		if ResourceLoader.exists(wp):
			var w := Sprite2D.new()
			w.texture = load(wp)
			w.rotation = 0
			w.position = Vector2(float(e.x) + 70, float(e.y) + 134)
			add_child(w)
		var sp := "res://assets/props/shelter_%s.png" % t
		if ResourceLoader.exists(sp):
			var sh := Sprite2D.new()
			sh.texture = load(sp)
			sh.position = Vector2(float(e.x) + 320, float(e.y) + 70)
			add_child(sh)

const VIEW_OFF := Vector2(-64, -32)  # 取景偏移：让围栏整体偏右下显示

func center_on(i: int) -> void:
	if i < 0 or i >= exp_enclosures.size():
		return
	var e = exp_enclosures[i]
	var world := get_parent()
	if world == null:
		return
	var cm = world.get_node_or_null("Cam")
	if cm != null:
		cm.call("center_on", Vector2(float(e.x) + 200, float(e.y) + 100) + VIEW_OFF)

func _exp_signs() -> void:
	for i in range(exp_enclosures.size()):
		var e = exp_enclosures[i]
		var ti: int = "CBAS".find(str(e.get("tier", "C")))
		if ti < 0:
			ti = 0
		var s := Sprite2D.new()
		s.texture = load("res://assets/props/sign_board.png")
		s.centered = true
		s.position = Vector2(float(e.x) + 360, float(e.y) + 178)
		s.scale = Vector2(1.0, 1.0)
		add_child(s)
		var l := Label.new()
		l.text = "%s#%03d %d" % ["CBAS"[ti], i, CAP[ti]]
		l.add_theme_font_override("font", load("res://assets/fonts/kuaile.ttf"))
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", Color(0.2, 0.12, 0.05))
		l.rotation = -PI / 4
		l.position = Vector2(float(e.x) + 360, float(e.y) + 178) + Vector2(-30, 6)
		add_child(l)

func _sync_sheep() -> void:
	for s in sheep_nodes:
		if s != null:
			s.queue_free()
	sheep_nodes.clear()
	var lim := mini(Economy.enc_sheep.size(), exp_enclosures.size())
	for i in range(lim):
		var cnt := int(Economy.enc_sheep[i])
		if cnt <= 0:
			continue
		var e = exp_enclosures[i]
		var r := Rect2(float(e.x) + 140, float(e.y) + 10, 260, 185)
		var ti: int = "CBAS".find(str(e.get("tier", "C")))
		if i < Economy.pasture_tiers.size():
			ti = int(Economy.pasture_tiers[i])
		if ti < 0:
			ti = 0
		for k in range(cnt):
			# 每只羊用(圈号,槽号)确定性种子：重建不瞬移
			var sr := RandomNumberGenerator.new()
			sr.seed = 1000003 * (i + 1) + 7919 * (k + 1)
			var s := Node2D.new()
			s.set_script(load("res://scripts/sheep.gd"))
			s.position = Vector2(r.position.x + 20 + sr.randf() * 220, r.position.y + 20 + sr.randf() * 145)
			sheep_root.add_child(s)
			s.set_bounds(r)
			var bn: String = str(BREED_TEX[ti][sr.randi() % BREED_TEX[ti].size()])
			if i < Economy.enc_breed.size() and k < Economy.enc_breed[i].size():
				bn = str(Economy.enc_breed[i][k])
			s.set_breed(_load_breed(bn))
			var sc: float = [1.0, 1.08, 1.16, 1.25][ti] * [1.0, 0.92, 0.85, 0.78][sr.randi() % 4]
			s.set_visual(sc, sr.randf() < 0.5)
			sheep_nodes.append(s)

func _build_gray() -> void:
	for i in range(exp_enclosures.size()):
		var e = exp_enclosures[i]
		var poly := Polygon2D.new()
		var x := float(e.x)
		var y := float(e.y)
		poly.polygon = PackedVector2Array([Vector2(x, y), Vector2(x + 400, y), Vector2(x + 400, y + 200), Vector2(x, y + 200)])
		poly.color = Color(0.25, 0.25, 0.25, 0.55)
		poly.z_index = 0
		add_child(poly)
		enc_gray.append(poly)
	_update_gray()

func _update_gray() -> void:
	for i in range(enc_gray.size()):
		enc_gray[i].visible = i >= Economy.pastures

func _breed_name_for(ti: int) -> String:
	var arr: Array = BREED_TEX[ti]
	return arr[rng.randi() % arr.size()]

func _load_breed(nm: String) -> Texture2D:
	var p := "res://assets/props/%s.png" % nm
	if ResourceLoader.exists(p):
		return load(p)
	return null

func _pick_enc() -> int:
	var lim := mini(Economy.pastures, exp_enclosures.size())
	# 优先最新牧区（高索引），已满区不动
	for i in range(lim - 1, -1, -1):
		var ti: int = "CBAS".find(str(exp_enclosures[i].get("tier", "C")))
		if ti < 0:
			ti = 0
		if int(enc_counts[i]) < CAP[ti]:
			enc_counts[i] = int(enc_counts[i]) + 1
			return i
	return -1

func _sheep_pos() -> Vector2:
	if rects.size() == 0 or rects[0] == null:
		return CENTER
	var r: Dictionary = rects[0]
	return Vector2(r.x + 30 + rng.randf() * (W - 60), r.y + 30 + rng.randf() * (H - 60))

func _paint(x: float, y: float) -> void:
	var world := get_parent()
	if world == null:
		return
	var ground = world.get_node_or_null("Ground")
	if ground == null:
		return
	for tx in range(int(x / T), int((x + W) / T) + 1):
		for ty in range(int(y / T), int((y + H) / T) + 1):
			if ground.get_cell_source_id(Vector2i(tx, ty)) == -1:
				ground.set_cell(Vector2i(tx, ty), 0, Vector2i(0, 0))

func _expand_cam(x: float, y: float) -> void:
	var world := get_parent()
	if world == null:
		return
	var cam = world.get_node_or_null("Player/Camera2D")
	if cam == null:
		return
	cam.limit_right = max(cam.limit_right, int(x + W) + T * 4)
	cam.limit_bottom = max(cam.limit_bottom, int(y + H) + T * 4)
	cam.limit_left = min(cam.limit_left, int(x) - T * 4)
	cam.limit_top = min(cam.limit_top, int(y) - T * 4)

func _respawn_all() -> void:
	for i in range(containers.size()):
		_remove(i)
	_paint_roads()
	for i in range(Economy.pasture_tiers.size()):
		_spawn(i, int(Economy.pasture_tiers[i]))
	_sync_sheep()

# 读取 layout.json 覆盖布局（改它无需改代码/重建，重启游戏生效）
func _load_layout() -> void:
	if not ResourceLoader.exists("res://layout.json"):
		return
	var f := FileAccess.open("res://layout.json", FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	f.close()
	if data == null:
		return
	if data.has("cols"): COLS = int(data.cols)
	if data.has("road"): ROAD = float(data.road)
	if data.has("plot_w"): W = float(data.plot_w)
	if data.has("plot_h"): H = float(data.plot_h)
	if data.has("center_x"): CENTER.x = float(data.center_x)
	if data.has("center_y"): CENTER.y = float(data.center_y)
	if data.has("pastures"): exp_pastures = data.pastures
	if data.has("roads"): exp_roads = data.roads
	if data.has("props"): exp_props = data.props
	if data.has("fences"): exp_fences = data.fences
	if data.has("enclosures"): exp_enclosures = data.enclosures
	if data.has("zoom"):
		var cam = get_parent().get_node_or_null("Player/Camera2D")
		if cam != null:
			cam.zoom = Vector2(float(data.zoom), float(data.zoom))

func _on_pasture_click(idx: int) -> void:
	var world := get_parent()
	if world == null:
		return
	var pnl = world.get_node_or_null("Panel")
	if pnl != null and pnl.has_method("open_pasture"):
		pnl.call("open_pasture", idx)