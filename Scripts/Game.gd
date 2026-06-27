extends Control

const GRID_SIZE: Vector2i = Vector2i(5, 5)
const TILE_SIZE: float = 64.0
const MOVE_INTERVAL: float = 0.3
const TRAIL_DASH_LENGTH: float = 10.0
const TRAIL_DASH_GAP: float = 7.0

const PLAYER_START: Vector2i = Vector2i(0, 4)
const EXIT_CELL: Vector2i = Vector2i(4, 0)
const STAR_CELLS: Array[Vector2i] = [Vector2i(4, 4), Vector2i(4, 1)]
const PLAYER_TEXTURE: Texture2D = preload("res://Resources/player_temp.png")
const FLOOR_TEXTURE: Texture2D = preload("res://Resources/Tiles/grass_handmade_64.png")
const WALL_TEXTURE: Texture2D = preload("res://Resources/Tiles/water_wall_64.png")
const STAR_TEXTURE: Texture2D = preload("res://Resources/star.svg")
const EXIT_TEXTURE: Texture2D = preload("res://Resources/exit_sign_wood.png")
const STICKER_TEXTURE: Texture2D = preload("res://Resources/left_turn_sticker.svg")

enum Direction {
	Up,
	Down,
	Left,
	Right,
}

@onready var board: Node2D = $Board
@onready var status_label: Label = $StatusLabel
@onready var play_button: Button = $PlayButton
@onready var back_button: Button = $BackButton
@onready var sticker_hint_label: Label = $StickerHintLabel

var board_scale: float = 1.0

var player_cell: Vector2i = PLAYER_START
var player_direction: Direction = Direction.Right
var sticker_cell: Vector2i = Vector2i(-1, -1)
var sticker_home_position: Vector2 = Vector2.ZERO
var is_dragging_sticker: bool = false
var is_playing: bool = false
var move_timer: float = 0.0

var player_rect: TextureRect
var sticker_rect: TextureRect
var exit_rect: TextureRect
var trail_layer: Node2D
var star_rects: Dictionary = {}


func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)
	back_button.pressed.connect(_go_to_level_select)
	_build_level()


func _process(delta: float) -> void:
	if not is_playing:
		return

	move_timer += delta
	if move_timer < MOVE_INTERVAL:
		return

	move_timer -= MOVE_INTERVAL
	_move_player_one_tile()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_to_level_select()
		return

	if is_playing:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _point_hits_sticker(event.position):
			is_dragging_sticker = true
			if sticker_rect.get_parent() == board:
				sticker_rect.reparent(self)
				sticker_rect.scale = Vector2.ONE * board_scale
				sticker_rect.global_position = event.position - Vector2.ONE * TILE_SIZE * board_scale * 0.5
		elif not event.pressed and is_dragging_sticker:
			is_dragging_sticker = false
			_drop_sticker(event.position)
		return

	if event is InputEventMouseMotion and is_dragging_sticker:
		sticker_rect.global_position = event.position - Vector2.ONE * TILE_SIZE * board_scale * 0.5


func _build_level() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	board_scale = 1.0
	var board_size: Vector2 = Vector2(GRID_SIZE) * TILE_SIZE
	board.position = Vector2((viewport_size.x - board_size.x) * 0.5, 310.0)
	board.scale = Vector2.ONE * board_scale

	_add_water_walls()

	for y in GRID_SIZE.y:
		for x in GRID_SIZE.x:
			var tile: TextureRect = _make_tile_rect()
			tile.position = Vector2(x, y) * TILE_SIZE
			board.add_child(tile)

	_add_grid_lines()

	trail_layer = Node2D.new()
	board.add_child(trail_layer)

	exit_rect = _make_icon(EXIT_TEXTURE, Vector2.ONE * 48.0)
	exit_rect.position = _cell_center(EXIT_CELL) - exit_rect.size * 0.5
	board.add_child(exit_rect)

	for cell: Vector2i in STAR_CELLS:
		var star: TextureRect = _make_icon(STAR_TEXTURE, Vector2.ONE * 48.0)
		star.position = _cell_center(cell) - star.size * 0.5
		board.add_child(star)
		star_rects[cell] = star

	player_rect = _make_icon(PLAYER_TEXTURE, Vector2.ONE * 48.0)
	player_rect.position = _player_icon_position(player_cell)
	board.add_child(player_rect)

	sticker_rect = _make_icon(STICKER_TEXTURE, Vector2.ONE * 48.0)
	sticker_rect.scale = Vector2.ONE * board_scale
	sticker_home_position = Vector2((viewport_size.x - sticker_rect.size.x) * 0.5, 872.0)
	sticker_rect.global_position = sticker_home_position
	add_child(sticker_rect)
	_update_movement_trail()


func _make_tile_rect() -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = FLOOR_TEXTURE
	rect.size = Vector2.ONE * TILE_SIZE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return rect


func _add_water_walls() -> void:
	for x in range(-1, GRID_SIZE.x + 1):
		_add_wall_tile(Vector2i(x, -1))
		_add_wall_tile(Vector2i(x, GRID_SIZE.y))

	for y in GRID_SIZE.y:
		_add_wall_tile(Vector2i(-1, y))
		_add_wall_tile(Vector2i(GRID_SIZE.x, y))


func _add_wall_tile(cell: Vector2i) -> void:
	var wall: TextureRect = _make_wall_tile_rect()
	wall.position = Vector2(cell) * TILE_SIZE
	board.add_child(wall)


func _make_wall_tile_rect() -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = WALL_TEXTURE
	rect.size = Vector2.ONE * TILE_SIZE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return rect


func _make_line_rect(line_position: Vector2, line_size: Vector2) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.color = Color(0.76, 0.76, 0.76)
	rect.position = line_position
	rect.size = line_size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func _add_grid_lines() -> void:
	var board_length: float = GRID_SIZE.x * TILE_SIZE
	for index in GRID_SIZE.x + 1:
		board.add_child(_make_line_rect(Vector2(index * TILE_SIZE, 0), Vector2(1.2, board_length)))
	for index in GRID_SIZE.y + 1:
		board.add_child(_make_line_rect(Vector2(0, index * TILE_SIZE), Vector2(board_length, 1.2)))


func _make_icon(texture: Texture2D, rect_size: Vector2) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = texture
	rect.size = rect_size
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return rect


func _on_play_pressed() -> void:
	if sticker_cell == Vector2i(-1, -1):
		status_label.text = "Place sticker first"
		return

	is_playing = true
	play_button.disabled = true
	sticker_hint_label.hide()
	status_label.text = "Playing"
	_update_movement_trail()


func _move_player_one_tile() -> void:
	var next_cell: Vector2i = player_cell + _direction_vector()
	if not _is_inside_grid(next_cell):
		is_playing = false
		status_label.text = "Stopped"
		return

	player_cell = next_cell
	player_rect.position = _player_icon_position(player_cell)

	if star_rects.has(player_cell):
		star_rects[player_cell].queue_free()
		star_rects.erase(player_cell)

	if player_cell == sticker_cell:
		_turn_left()

	if player_cell == EXIT_CELL and star_rects.is_empty():
		is_playing = false
		status_label.text = "Level Complete"

	_update_movement_trail()


func _drop_sticker(point: Vector2) -> void:
	var cell: Vector2i = _global_to_cell(point)
	if _can_place_sticker(cell):
		sticker_cell = cell
		sticker_rect.reparent(board)
		sticker_rect.scale = Vector2.ONE
		sticker_rect.position = _cell_to_local(cell)
		status_label.text = "Click Play"
		_update_movement_trail()
	else:
		if sticker_cell == Vector2i(-1, -1):
			sticker_rect.scale = Vector2.ONE * board_scale
			sticker_rect.global_position = sticker_home_position
		else:
			sticker_rect.reparent(board)
			sticker_rect.scale = Vector2.ONE
			sticker_rect.position = _cell_to_local(sticker_cell)
		_update_movement_trail()


func _update_movement_trail() -> void:
	if trail_layer == null:
		return

	for child: Node in trail_layer.get_children():
		child.queue_free()

	var path: Array[Vector2i] = _predict_path()
	for index in range(path.size() - 1):
		_add_dashed_segment(_cell_center(path[index]), _cell_center(path[index + 1]))


func _predict_path() -> Array[Vector2i]:
	var path: Array[Vector2i] = [player_cell]
	var simulated_cell: Vector2i = player_cell
	var simulated_direction: Direction = player_direction

	for step in GRID_SIZE.x * GRID_SIZE.y + 1:
		var next_cell: Vector2i = simulated_cell + _direction_vector_for(simulated_direction)
		if not _is_inside_grid(next_cell):
			break

		path.append(next_cell)
		simulated_cell = next_cell

		if simulated_cell == sticker_cell:
			simulated_direction = _left_of(simulated_direction)

		if simulated_cell == EXIT_CELL and star_rects.is_empty():
			break

	return path


func _add_dashed_segment(start: Vector2, end: Vector2) -> void:
	var delta: Vector2 = end - start
	var length: float = delta.length()
	if length <= 0.0:
		return

	var direction: Vector2 = delta / length
	var distance: float = 0.0
	while distance < length:
		var dash_end_distance: float = min(distance + TRAIL_DASH_LENGTH, length)
		var line: Line2D = Line2D.new()
		line.default_color = Color(0.9, 0.16, 0.14, 0.72)
		line.width = 1.8
		line.add_point(start + direction * distance)
		line.add_point(start + direction * dash_end_distance)
		trail_layer.add_child(line)
		distance += TRAIL_DASH_LENGTH + TRAIL_DASH_GAP


func _turn_left() -> void:
	player_direction = _left_of(player_direction)


func _left_of(direction: Direction) -> Direction:
	match direction:
		Direction.Up:
			return Direction.Left
		Direction.Left:
			return Direction.Down
		Direction.Down:
			return Direction.Right
		Direction.Right:
			return Direction.Up

	return Direction.Right


func _direction_vector() -> Vector2i:
	return _direction_vector_for(player_direction)


func _direction_vector_for(direction: Direction) -> Vector2i:
	match direction:
		Direction.Up:
			return Vector2i.UP
		Direction.Down:
			return Vector2i.DOWN
		Direction.Left:
			return Vector2i.LEFT
		Direction.Right:
			return Vector2i.RIGHT

	return Vector2i.RIGHT


func _can_place_sticker(cell: Vector2i) -> bool:
	if not _is_inside_grid(cell):
		return false
	return cell != PLAYER_START and cell != EXIT_CELL


func _is_inside_grid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < GRID_SIZE.x and cell.y >= 0 and cell.y < GRID_SIZE.y


func _point_hits_sticker(point: Vector2) -> bool:
	var size: Vector2 = sticker_rect.size * sticker_rect.get_global_transform().get_scale()
	return Rect2(sticker_rect.global_position, size).has_point(point)


func _global_to_cell(point: Vector2) -> Vector2i:
	var local: Vector2 = board.to_local(point)
	return Vector2i(floori(local.x / TILE_SIZE), floori(local.y / TILE_SIZE))


func _cell_to_local(cell: Vector2i) -> Vector2:
	return Vector2(cell) * TILE_SIZE


func _cell_center(cell: Vector2i) -> Vector2:
	return _cell_to_local(cell) + Vector2.ONE * TILE_SIZE * 0.5


func _player_icon_position(cell: Vector2i) -> Vector2:
	return _cell_center(cell) - player_rect.size * 0.5


func _go_to_level_select() -> void:
	get_tree().change_scene_to_file("res://Scenes/LevelSelect.tscn")
