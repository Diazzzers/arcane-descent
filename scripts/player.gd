extends CharacterBody2D
const SpriteAnimHelper = preload("res://scripts/animation_library.gd")
## Mage controlled using WASD + mouse. Skills are granted by apply_upgrade().
signal fireball_cast(origin: Vector2, aim: Vector2, damage: float, amount: int, radius: float, burning: bool)
signal hands_cast(origin: Vector2, aim: Vector2, damage: float, reach: float)
signal meteor_cast(target_point: Vector2, damage: float, radius: float)
signal dash_cast(at: Vector2)
signal health_changed(current: float, maximum: float)
signal stats_changed()
signal dead()

var hp := 110.0
var max_hp := 110.0
var speed := 270.0
var bolt_damage := 17.0
var bolt_interval := 0.22
var bolt_size := 11.0
var bolt_count := 1
var can_burn := false
var explode_on_kill := false
var kill_healing := 0.0
var has_hands := false
var has_meteor := false
var hands_level := 0
var meteor_level := 0
var control_enabled := true
var spells_enabled := true

var fire_timer := 0.0
var hands_timer := 0.0
var meteor_timer := 0.0
var dash_timer := 0.0
var dash_cooldown := 2.1
var invulnerable := 0.0
var dash_left := 0.0
var dash_direction := Vector2.RIGHT
var aim_direction := Vector2.RIGHT
var glow_phase := 0.0
var sprite: AnimatedSprite2D
var cast_anim_left := 0.0

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	var hitbox := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 17.0
	hitbox.shape = shape
	add_child(hitbox)
	# The camera follows the hero inside the large level, while HUD stays fixed.
	var follow_camera := Camera2D.new()
	follow_camera.zoom = Vector2.ONE
	follow_camera.position_smoothing_enabled = true
	follow_camera.position_smoothing_speed = 6.5
	follow_camera.limit_left = 0
	follow_camera.limit_top = 0
	follow_camera.limit_right = 2606
	follow_camera.limit_bottom = 1955
	add_child(follow_camera)
	follow_camera.make_current()
	sprite = SpriteAnimHelper.create_actor("mage")
	sprite.scale = Vector2(0.82, 0.82)
	# Sprite frame 390x270, art anchored to y=250 -> feet at character origin.
	sprite.position.y = -(164.0 - 95.0) * sprite.scale.y
	add_child(sprite)
	health_changed.emit(hp, max_hp)
	stats_changed.emit()

func _physics_process(delta: float) -> void:
	glow_phase += delta * 6.0
	cast_anim_left = maxf(0.0, cast_anim_left - delta)
	fire_timer = maxf(0.0, fire_timer - delta)
	hands_timer = maxf(0.0, hands_timer - delta)
	meteor_timer = maxf(0.0, meteor_timer - delta)
	dash_timer = maxf(0.0, dash_timer - delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	if not control_enabled:
		velocity = Vector2.ZERO
		queue_redraw()
		return
	var mouse_vector := get_global_mouse_position() - global_position
	if mouse_vector.length() > 0.5:
		aim_direction = mouse_vector.normalized()
	var move_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if Input.is_action_just_pressed("dash") and dash_timer <= 0.0:
		dash_direction = move_vector.normalized() if move_vector.length() > 0.01 else aim_direction
		dash_left = 0.25
		dash_timer = dash_cooldown
		invulnerable = 0.28
		dash_cast.emit(global_position)
		_play_hero_animation("dash")
	if dash_left > 0.0:
		dash_left -= delta
		velocity = dash_direction * 900.0
	else:
		velocity = move_vector * speed
	move_and_slide()
	if spells_enabled and Input.is_action_pressed("attack") and fire_timer <= 0.0:
		fire_timer = bolt_interval
		fireball_cast.emit(global_position + aim_direction * 27.0, aim_direction, bolt_damage, bolt_count, bolt_size, can_burn)
		cast_anim_left = 0.52
	if spells_enabled and Input.is_action_just_pressed("fire_hands") and has_hands and hands_timer <= 0.0:
		hands_timer = maxf(2.5, 5.0 - hands_level * 0.45)
		hands_cast.emit(global_position, aim_direction, 31.0 + hands_level * 19.0, 160.0 + hands_level * 25.0)
		cast_anim_left = 0.58
	if spells_enabled and Input.is_action_just_pressed("meteor") and has_meteor and meteor_timer <= 0.0:
		meteor_timer = maxf(4.0, 8.0 - meteor_level * 0.8)
		var point := get_global_mouse_position()
		point.x = clampf(point.x, 310.0, 2290.0)
		point.y = clampf(point.y, 325.0, 1660.0)
		meteor_cast.emit(point, 70.0 + meteor_level * 33.0, 105.0 + meteor_level * 15.0)
		cast_anim_left = 0.58
	var look_vector: Vector2 = aim_direction if cast_anim_left > 0.0 else move_vector if move_vector.length() > 0.08 else aim_direction
	var face: String = "side" if absf(look_vector.x) > absf(look_vector.y) * 0.82 else "down" if look_vector.y >= 0.0 else "up"
	if dash_left > 0.0:
		_play_hero_animation("dash")
	elif cast_anim_left > 0.0:
		_play_hero_animation("cast_" + face)
	elif move_vector.length() > 0.08:
		_play_hero_animation("walk_" + face)
	else:
		_play_hero_animation("idle_" + face)
	sprite.flip_h = look_vector.x < 0.0
	sprite.modulate = Color(1, 1, 1, 0.42) if invulnerable > 0 and int(invulnerable * 13) % 2 == 0 else Color.WHITE
	queue_redraw()

func _play_hero_animation(anim: String) -> void:
	if sprite == null:
		return
	if sprite.animation == anim and sprite.is_playing():
		return
	sprite.play(anim)

func take_damage(value: float, hit_from: Vector2) -> void:
	if hp <= 0.0 or invulnerable > 0.0:
		return
	hp = maxf(0.0, hp - value)
	invulnerable = 0.76
	velocity += hit_from.normalized() * 75.0
	health_changed.emit(hp, max_hp)
	if hp <= 0.0:
		control_enabled = false
		dead.emit()

func heal(value: float) -> void:
	if hp <= 0.0:
		return
	hp = minf(max_hp, hp + value)
	health_changed.emit(hp, max_hp)

func apply_upgrade(id: String) -> void:
	match id:
		"hands":
			has_hands = true
			hands_level += 1
		"meteor":
			has_meteor = true
			meteor_level += 1
		"multishot": bolt_count = mini(4, bolt_count + 1)
		"ember": can_burn = true
		"rapid": bolt_interval = maxf(0.105, bolt_interval - 0.028)
		"power": bolt_damage += 7.0
		"large": bolt_size += 4.0
		"swift": speed += 36.0
		"vitality":
			max_hp += 32.0
			heal(40.0)
		"healing": kill_healing += 3.0
		"combustion": explode_on_kill = true
		"dash": dash_cooldown = maxf(0.8, dash_cooldown - 0.4)
	stats_changed.emit()

func cooldown_description() -> String:
	var text_value := "ЛКМ  ОГНЕННЫЙ ШАР"
	text_value += "      ПКМ  " + ("%.1fс" % hands_timer if has_hands and hands_timer > 0.0 else "ЛАДОНИ" if has_hands else "ЗАКРЫТО")
	text_value += "      Q  " + ("%.1fс" % meteor_timer if has_meteor and meteor_timer > 0.0 else "МЕТЕОРИТ" if has_meteor else "ЗАКРЫТО")
	text_value += "      SPACE  " + ("%.1fс" % dash_timer if dash_timer > 0.0 else "РЫВОК")
	return text_value

func _draw() -> void:
	draw_ellipse_shadow()
	var ring := Color(1, 0.47, 0.16, 0.27 + 0.07 * sin(glow_phase))
	draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 44, ring, 2.5)
	if dash_left > 0:
		draw_arc(Vector2.ZERO, 37.0, 0.0, TAU, 40, Color(1, 0.71, 0.26, 0.7), 3.0)

func draw_ellipse_shadow() -> void:
	draw_set_transform(Vector2(1, 13), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 29, Color(0, 0, 0, 0.33))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
