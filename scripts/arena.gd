extends Node2D
## Four explorable rooms are separate hand-painted images; the portal changes rooms.
## All rooms use the same spacious world-scale, so camera and spell limits remain stable.
const LEFT: float = 295.0
const RIGHT: float = 2310.0
const TOP: float = 315.0
const BOTTOM: float = 1670.0
const CENTER: Vector2 = Vector2(1303.0, 985.0)
const PORTAL_POS: Vector2 = Vector2(2120.0, 1010.0)
const TREASURE_POS: Vector2 = Vector2(1303.0, 675.0)
const ROOM_TEXTURES := {
    1: "res://assets/rooms/room_1_entrance.jpg",
    2: "res://assets/rooms/room_2_battle.jpg",
    3: "res://assets/rooms/room_3_treasure.jpg",
    4: "res://assets/rooms/room_4_elite.jpg"
}

var floor_number: int = 1
var room_number: int = 1
var portal_open: bool = false
var shrine_open: bool = false
var pulse: float = 0.0
var background: Sprite2D

func _ready() -> void:
    background = Sprite2D.new()
    background.centered = false
    background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    background.z_index = -20
    add_child(background)
    _create_wall(Vector2((LEFT + RIGHT) * 0.5, TOP - 18.0), Vector2(RIGHT - LEFT + 80.0, 36.0))
    _create_wall(Vector2((LEFT + RIGHT) * 0.5, BOTTOM + 18.0), Vector2(RIGHT - LEFT + 80.0, 36.0))
    _create_wall(Vector2(LEFT - 18.0, (TOP + BOTTOM) * 0.5), Vector2(36.0, BOTTOM - TOP + 80.0))
    _create_wall(Vector2(RIGHT + 18.0, (TOP + BOTTOM) * 0.5), Vector2(36.0, BOTTOM - TOP + 80.0))
    set_room(1)

func _create_wall(point: Vector2, dimensions: Vector2) -> void:
    var wall := StaticBody2D.new()
    wall.position = point
    wall.collision_layer = 1
    wall.collision_mask = 0
    var hitbox := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = dimensions
    hitbox.shape = shape
    wall.add_child(hitbox)
    add_child(wall)

func portal_position() -> Vector2:
    return PORTAL_POS

func treasure_position() -> Vector2:
    return TREASURE_POS

func set_floor_number(number: int) -> void:
    floor_number = number

func set_room(number: int) -> void:
    room_number = clampi(number, 1, 4)
    portal_open = false
    shrine_open = false
    if background != null:
        var path: String = ROOM_TEXTURES[room_number]
        background.texture = load(path) as Texture2D
    queue_redraw()

func set_portal_open(opened: bool) -> void:
    portal_open = opened
    queue_redraw()

func set_shrine_open(opened: bool) -> void:
    shrine_open = opened
    queue_redraw()

func _process(delta: float) -> void:
    pulse += delta
    queue_redraw()

func _draw() -> void:
    var intensity: float = 0.035 + 0.025 * (sin(pulse * 1.25) + 1.0)
    draw_arc(CENTER, 170.0, 0.0, TAU, 96, Color(1.0, 0.36, 0.10, intensity), 3.0)
    if portal_open:
        _draw_indicator(PORTAL_POS, Color(1.0, 0.52, 0.15), 49.0)
    if shrine_open:
        _draw_indicator(TREASURE_POS, Color(0.53, 0.79, 1.0), 55.0)

func _draw_indicator(center_point: Vector2, c: Color, radius: float) -> void:
    var pulse_size: float = sin(pulse * 3.5) * 4.5
    draw_circle(center_point, radius + 8.0 + pulse_size, Color(c.r,c.g,c.b,0.13))
    draw_arc(center_point, radius + pulse_size, 0.0, TAU, 64, Color(c.r,c.g,c.b,0.9), 5.0)
    draw_arc(center_point, radius - 13.0, 0.0, TAU, 64, Color(1,0.9,0.57,0.55), 2.0)
    draw_line(center_point + Vector2(-14,0), center_point + Vector2(14,0), c, 3.0)
    draw_line(center_point + Vector2(0,-14), center_point + Vector2(0,14), c, 3.0)
