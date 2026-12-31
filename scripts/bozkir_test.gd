extends Node2D

@onready var zemin_layer: TileMapLayer = $ZeminLayer
@onready var detay_layer: TileMapLayer = $DetayLayer
@onready var camera: Camera2D = $Camera2D

const MAP_SIZE: int = 15

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	
	var zemin_tileset := _create_isometric_tileset([
		"res://tiles_96/grass_dry/grass_dry_v0.png",
		"res://tiles_96/grass_dry/grass_dry_v1.png",
		"res://tiles_96/grass_dry/grass_dry_v2.png",
		"res://tiles_96/grass_dry/grass_dry_v3.png",
		"res://tiles_96/dirt/dirt_v0.png",
		"res://tiles_96/dirt/dirt_v1.png",
		"res://tiles_96/dirt/dirt_v2.png",
		"res://tiles_96/dirt/dirt_v3.png"
	])
	zemin_layer.tile_set = zemin_tileset
	zemin_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	
	var detay_tileset := _create_isometric_tileset([
		"res://assets/terrain/nature_96/autumn/boulders_r0.png",
		"res://assets/terrain/nature_96/autumn/boulders_r1.png",
		"res://assets/terrain/nature_96/autumn/boulders_r2.png",
		"res://assets/terrain/nature_96/autumn/boulders_r3.png"
	])
	detay_layer.tile_set = detay_tileset
	detay_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	
	_generate_bozkir_map()
	
	# Kamerayı 15x15 izometrik haritanın ortasına (7, 7) hizala
	if camera:
		camera.position = zemin_layer.map_to_local(Vector2i(7, 7))

func _create_isometric_tileset(texture_paths: Array[String]) -> TileSet:
	var ts := TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	ts.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_RIGHT
	ts.tile_size = Vector2i(32, 16)
	
	for i in range(texture_paths.size()):
		var path := texture_paths[i]
		if not ResourceLoader.exists(path):
			continue
		var tex := ResourceLoader.load(path) as Texture2D
		if tex == null:
			continue
		var source := TileSetAtlasSource.new()
		source.texture = tex
		source.texture_region_size = Vector2i(tex.get_width(), tex.get_height())
		source.create_tile(Vector2i(0, 0))
		ts.add_source(source, i)
	return ts

func _generate_bozkir_map() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	
	for y in range(MAP_SIZE):
		for x in range(MAP_SIZE):
			var coords := Vector2i(x, y)
			# Ana zemin: kuru sarı otlu bozkır (source 0..3)
			var source_id: int = rng.randi_range(0, 3)
			
			# Orta kısımda kutsal taş/toprak patika ve açıklık (source 4..7)
			var dist_center := Vector2(x - 7, y - 7).length()
			if dist_center <= 2.2 or abs(x - y) <= 0 and x >= 2 and x <= 12:
				source_id = rng.randi_range(4, 7)
			
			zemin_layer.set_cell(coords, source_id, Vector2i(0, 0))
			
			# Kenarlarda ve patika dışında taş/kaya çeşitliliği
			if source_id < 4 and rng.randf() < 0.12:
				var rock_id: int = rng.randi_range(0, 3)
				detay_layer.set_cell(coords, rock_id, Vector2i(0, 0))
