extends SceneTree

# 构建大型 2D 场景地图验证工程：
#  - TileSet（图块图集源 + 物理碰撞层）
#  - 程序化地形（FastNoiseLite 高度/湿度 -> 草地/泥土/沙地/水）
#  - 装饰层（树/石/花/丛/房屋）
#  - 玩家 CharacterBody2D + Camera2D（跟随 + 边界限制）
#  - Parallax2D 远景山脉
# 保存为 scenes/world.tscn

const T := 32
const MAP_W := 240   # 图块列数
const MAP_H := 180    # 图块行数

# 分支区域（矩形区域，覆盖默认噪声地形）
const ZONES := [
	{"name": "village", "rect": Rect2i(100, 70, 41, 41)},
	{"name": "forest",  "rect": Rect2i(10, 20, 71, 71)},
	{"name": "lake",    "rect": Rect2i(170, 15, 61, 61)},
	{"name": "desert",  "rect": Rect2i(170, 105, 61, 66)},
	{"name": "rocky",   "rect": Rect2i(10, 100, 71, 71)},
]

# 图块名 -> 图集坐标（4 列 x 3 行）
const ATLAS := {
	"grass": Vector2i(0, 0), "grass2": Vector2i(1, 0),
	"dirt": Vector2i(2, 0), "sand": Vector2i(3, 0),
	"water": Vector2i(0, 1), "path": Vector2i(1, 1),
	"stone": Vector2i(2, 1), "tree": Vector2i(3, 1),
	"rock": Vector2i(0, 2), "house": Vector2i(1, 2),
	"flower": Vector2i(2, 2), "bush": Vector2i(3, 2),
	"road_dirt": Vector2i(0, 3), "road_stone": Vector2i(1, 3),
	"road_brick": Vector2i(2, 3), "road_marble": Vector2i(3, 3),
}
const SOLID := ["water", "stone", "tree", "rock", "house"]

# 牧区品阶视觉：围栏材质 / 草色 tint / 相对中心偏移
const TIER_FENCE := ["fence_wood", "fence_wood", "fence_stone", "fence_iron"]
const TIER_TINT := [Color(0.7, 0.6, 0.2, 0.22), Color(0.3, 0.6, 0.2, 0.18), Color(0.2, 0.7, 0.2, 0.28), Color(0.1, 0.8, 0.3, 0.34)]
const TIER_DEFS := [
	[0, -420, -320], [1, 220, -320], [2, -420, 60], [3, 220, 60],
]

const CLEAN := true  # 纯净模式：只铺草地+围栏，其余后续按需加

func _initialize():
	DirAccess.make_dir_recursive_absolute("res://scenes")
	var world := Node2D.new()
	world.name = "World"
	world.set_script(load("res://scripts/world.gd"))

	var tileset := _make_tileset()

	# 背景视差
	var parallax := Parallax2D.new()
	parallax.name = "Parallax"
	parallax.scroll_scale = Vector2(0.3, 0.1)
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/bg/mountains.png")
	bg.centered = false
	parallax.add_child(bg)
	world.add_child(parallax)

	# 地面层
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = tileset
	world.add_child(ground)

	# 装饰层（Y 排序，让树/房屋有前后遮挡）
	var deco := TileMapLayer.new()
	deco.name = "Deco"
	deco.tile_set = tileset
	deco.y_sort_enabled = true
	world.add_child(deco)

	if CLEAN:
		_flat_ground(ground)
	else:
		_terrain(ground, deco)
		_place_props(world)
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	hud.set_script(load("res://scripts/hud.gd"))
	world.add_child(hud)
	var panel := CanvasLayer.new()
	panel.name = "Panel"
	panel.set_script(load("res://scripts/panel.gd"))
	world.add_child(panel)
	var pastures_node := Node2D.new()
	pastures_node.name = "Pastures"
	pastures_node.set_script(load("res://scripts/pastures.gd"))
	world.add_child(pastures_node)
	var codex_node := CanvasLayer.new()
	codex_node.name = "Codex"
	codex_node.layer = 10  # 图鉴盖在行情/新闻之上
	codex_node.set_script(load("res://scripts/codex.gd"))
	world.add_child(codex_node)
	var market_node := CanvasLayer.new()
	market_node.name = "Market"
	market_node.layer = 5
	market_node.set_script(load("res://scripts/market.gd"))
	world.add_child(market_node)
	var ruler_node := Node2D.new()
	ruler_node.name = "Ruler"
	ruler_node.set_script(load("res://scripts/ruler.gd"))
	world.add_child(ruler_node)

	# 镜头（无玩家角色）
	var cam_node := Node2D.new()
	cam_node.name = "Cam"
	cam_node.set_script(load("res://scripts/camera.gd"))
	cam_node.position = Vector2(MAP_W * T * 0.5, MAP_H * T * 0.5)
	if FileAccess.file_exists("res://layout.json"):
		var lf := FileAccess.open("res://layout.json", FileAccess.READ)
		if lf != null:
			var ld = JSON.parse_string(lf.get_as_text())
			lf.close()
			if ld != null and ld.has("enclosures") and ld.enclosures.size() > 0:
				var e0 = ld.enclosures[0]
				cam_node.position = Vector2(float(e0.x) + 200, float(e0.y) + 100)
	world.add_child(cam_node)

	var ps := PackedScene.new()
	_set_owner_recursive(world, world)
	print("BUILD child_count=", world.get_child_count())
	var pack_err := ps.pack(world)
	print("BUILD pack_err=", pack_err)
	var err := ResourceSaver.save(ps, "res://scenes/world.tscn")
	print("BUILD scene save err=", err)
	print("BUILD map=", MAP_W, "x", MAP_H, " px=", MAP_W * T, "x", MAP_H * T)
	quit()

func _make_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	# 4.7 新物理层 API：先添加一个物理层
	ts.add_physics_layer(0)
	ts.set_physics_layer_collision_layer(0, 1)

	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/tiles/tileset_atlas.png")
	src.texture_region_size = Vector2i(T, T)
	for name in ATLAS:
		src.create_tile(ATLAS[name])
	# 先把 source 挂到 TileSet，tile_data 才能访问物理层
	ts.add_source(src, 0)
	# 再给实心图块加整格碰撞
	for name in SOLID:
		var td := src.get_tile_data(ATLAS[name], 0)
		td.set_collision_polygons_count(0, 1)
		td.set_collision_polygon_points(0, 0, PackedVector2Array([
			Vector2(0, 0), Vector2(T, 0), Vector2(T, T), Vector2(0, T)
		]))
	return ts

func _flat_ground(ground: TileMapLayer) -> void:
	for x in range(MAP_W):
		for y in range(MAP_H):
			ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))

func _terrain(ground: TileMapLayer, deco: TileMapLayer) -> void:
	var height := FastNoiseLite.new()
	height.seed = 1337
	height.frequency = 0.04
	var moisture := FastNoiseLite.new()
	moisture.seed = 4242
	moisture.frequency = 0.06
	var rng := RandomNumberGenerator.new()
	rng.seed = 99

	for y in range(MAP_H):
		for x in range(MAP_W):
			var cell := Vector2i(x, y)
			var zone := _zone_at(x, y)
			var base := "grass"
			match zone:
				"forest":
					base = "grass2" if rng.randf() < 0.6 else "grass"
				"lake":
					var r := _zone_rect_at(x, y)
					base = "sand" if _near_edge(r, x, y, 2) else "water"
				"desert":
					base = "stone" if rng.randf() < 0.12 else "sand"
				"rocky":
					base = "stone" if rng.randf() < 0.5 else "dirt"
				"village":
					base = "grass"
				_:
					var h := height.get_noise_2d(x, y)
					var m := moisture.get_noise_2d(x, y)
					if h < -0.45:
						base = "water"
					elif h < -0.30:
						base = "sand"
					elif m > 0.35:
						base = "grass2"
					elif m < -0.4:
						base = "dirt"
			ground.set_cell(cell, 0, ATLAS[base])
			_deco_for(zone, base, cell, deco, rng)

	_village(ground, deco)
	_connect_paths(ground)

func _zone_at(x: int, y: int) -> String:
	for z in ZONES:
		var r: Rect2i = Rect2i(z.rect)
		if r.has_point(Vector2i(x, y)):
			return String(z.name)
	return ""

func _zone_rect_at(x: int, y: int) -> Rect2i:
	for z in ZONES:
		var r: Rect2i = Rect2i(z.rect)
		if r.has_point(Vector2i(x, y)):
			return r
	return Rect2i()

func _near_edge(r: Rect2i, x: int, y: int, d: int) -> bool:
	return x <= r.position.x + d or x >= r.end.x - d or y <= r.position.y + d or y >= r.end.y - d

func _deco_for(zone: String, base: String, cell: Vector2i, deco: TileMapLayer, rng: RandomNumberGenerator) -> void:
	var r := rng.randf()
	match zone:
		"forest":
			if r < 0.22:
				deco.set_cell(cell, 0, ATLAS["tree"])
			elif r < 0.34:
				deco.set_cell(cell, 0, ATLAS["bush"])
			elif r < 0.40:
				deco.set_cell(cell, 0, ATLAS["flower"])
		"desert":
			if r < 0.05:
				deco.set_cell(cell, 0, ATLAS["rock"])
		"rocky":
			if r < 0.14:
				deco.set_cell(cell, 0, ATLAS["rock"])
		_:
			if base == "grass" or base == "grass2":
				if r < 0.03:
					deco.set_cell(cell, 0, ATLAS["tree"])
				elif r < 0.05:
					deco.set_cell(cell, 0, ATLAS["rock"])
				elif r < 0.09:
					deco.set_cell(cell, 0, ATLAS["bush"])
				elif r < 0.12:
					deco.set_cell(cell, 0, ATLAS["flower"])

func _village(ground: TileMapLayer, deco: TileMapLayer) -> void:
	# 村庄：网格街道 + 房屋
	for yy in range(70, 111):
		for xx in range(100, 141):
			if (xx - 100) % 8 == 3 or (yy - 70) % 8 == 3:
				ground.set_cell(Vector2i(xx, yy), 0, ATLAS["path"])
	for p in [Vector2i(104, 74), Vector2i(120, 74), Vector2i(136, 74), Vector2i(104, 98), Vector2i(136, 98)]:
		deco.set_cell(p, 0, ATLAS["house"])

func _connect_paths(ground: TileMapLayer) -> void:
	# 横向主干道 + 两条纵向支路，连接各分区
	for x in range(MAP_W):
		ground.set_cell(Vector2i(x, 89), 0, ATLAS["path"])
		ground.set_cell(Vector2i(x, 90), 0, ATLAS["path"])
	for y in range(MAP_H):
		ground.set_cell(Vector2i(40, y), 0, ATLAS["path"])
		ground.set_cell(Vector2i(41, y), 0, ATLAS["path"])
	for y in range(90, 150):
		ground.set_cell(Vector2i(200, y), 0, ATLAS["path"])
		ground.set_cell(Vector2i(201, y), 0, ATLAS["path"])

func _set_owner_recursive(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		_set_owner_recursive(child, root)

func _make_player(tileset: TileSet) -> CharacterBody2D:
	var body := CharacterBody2D.new()
	body.name = "Player"
	body.set_script(load("res://scripts/player.gd"))

	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load("res://assets/player/player.png")
	body.add_child(sprite)

	var col := CollisionShape2D.new()
	col.name = "Collision"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 12)
	col.shape = shape
	col.position = Vector2(0, 18)
	body.add_child(col)

	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.position_smoothing_enabled = true
	cam.zoom = Vector2(3.2, 3.2)
	body.add_child(cam)
	return body

func _place_props(world: Node2D) -> void:
	var cx := MAP_W * T * 0.5
	var cy := MAP_H * T * 0.5
	var buildings := [
		["barn", cx - 40, cy - 150],
		["water_tower", cx + 60, cy - 150],
		["well", cx - 90, cy - 40],
		["market_stall", cx + 90, cy - 40],
		["hay_shed", cx - 90, cy + 60],
		["scarecrow", cx - 150, cy - 100],
		["sign_post", cx, cy + 70],
	]
	for b in buildings:
		var spr := Sprite2D.new()
		spr.name = "Prop_" + String(b[0])
		spr.texture = load("res://assets/props/%s.png" % String(b[0]))
		spr.position = Vector2(b[1], b[2])
		spr.centered = true
		spr.z_index = 5
		world.add_child(spr)
	_fence_rect(world, cx - 160, cy + 120, 320, 200)

func _fence_rect(world: Node2D, x: float, y: float, w: float, h: float) -> void:
	var fx := x
	while fx <= x + w:
		_fence_at(world, fx, y)
		_fence_at(world, fx, y + h)
		fx += T
	var fy := y
	while fy <= y + h:
		_fence_at(world, x, fy)
		_fence_at(world, x + w, fy)
		fy += T

func _fence_at(world: Node2D, px: float, py: float) -> void:
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/props/fence_wood.png")
	spr.position = Vector2(px, py)
	spr.centered = true
	world.add_child(spr)

func _place_sheep(world: Node2D) -> void:
	var cx := MAP_W * T * 0.5
	var cy := MAP_H * T * 0.5
	var spots := [
		Vector2(cx - 120, cy + 160), Vector2(cx - 60, cy + 200), Vector2(cx, cy + 170),
		Vector2(cx + 60, cy + 210), Vector2(cx + 120, cy + 170), Vector2(cx - 30, cy + 260),
	]
	for p in spots:
		var s := Node2D.new()
		s.set_script(load("res://scripts/sheep.gd"))
		s.position = p
		world.add_child(s)

func _place_pastures(world: Node2D, deco: TileMapLayer) -> void:
	var cx := MAP_W * T * 0.5
	var cy := MAP_H * T * 0.5
	var w := 220.0
	var h := 160.0
	for d in TIER_DEFS:
		var tier := int(d[0])
		var x := cx + float(d[1])
		var y := cy + float(d[2])
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])
		poly.color = TIER_TINT[tier]
		world.add_child(poly)
		_fence_rect_tex(world, x, y, w, h, TIER_FENCE[tier])
		var sign_spr := Sprite2D.new()
		sign_spr.texture = load("res://assets/props/sign_post.png")
		sign_spr.position = Vector2(x, y)
		world.add_child(sign_spr)
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + tier
		for i in range((tier + 1) * 3):
			var tx := int((x + 20 + rng.randf() * (w - 40)) / T)
			var ty := int((y + 20 + rng.randf() * (h - 40)) / T)
			if tier >= 2:
				deco.set_cell(Vector2i(tx, ty), 0, ATLAS["tree"])
			else:
				deco.set_cell(Vector2i(tx, ty), 0, ATLAS["flower"])

func _fence_rect_tex(world: Node2D, x: float, y: float, w: float, h: float, tex_name: String) -> void:
	var tex := load("res://assets/props/%s.png" % tex_name)
	var fx := x
	while fx <= x + w:
		_fence_sprite(world, fx, y, tex)
		_fence_sprite(world, fx, y + h, tex)
		fx += T
	var fy := y
	while fy <= y + h:
		_fence_sprite(world, x, fy, tex)
		_fence_sprite(world, x + w, fy, tex)
		fy += T

func _fence_sprite(world: Node2D, px: float, py: float, tex: Texture2D) -> void:
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.position = Vector2(px, py)
	spr.centered = true
	world.add_child(spr)