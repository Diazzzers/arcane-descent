extends CharacterBody2D
const SpriteAnimHelper = preload("res://scripts/animation_library.gd")
## Enemy types: slime, wraith, cultist, and boss.
signal defeated(enemy: Node2D, death_point: Vector2, is_boss: bool)
signal ranged_shot(origin: Vector2, direction: Vector2, damage: float, is_boss: bool)
signal boss_slam(center: Vector2, radius: float)

var kind := "slime"
var floor_level := 1
var target: Node2D
var hp := 40.0
var max_hp := 40.0
var move_speed := 100.0
var touch_damage := 10.0
var radius := 20.0
var frozen := false
var attack_timer := 0.0
var touch_timer := 0.0
var slam_timer := 4.0
var warning_left := -1.0
var burn_left := 0.0
var burn_amount := 0.0
var burn_tick := 0.0
var damage_flash := 0.0
var bob := 0.0
var sprite: AnimatedSprite2D
var action_anim_left := 0.0

func configure(enemy_kind: String, level: int, chasing: Node2D) -> void:
	kind = enemy_kind
	floor_level = level
	target = chasing
	match kind:
		"slime":
			max_hp = 23 + level * 9
			move_speed = 112 + level * 5
			touch_damage = 9 + level
			radius = 19
		"wraith":
			max_hp = 28 + level * 9
			move_speed = 152 + level * 5
			touch_damage = 9 + level
			radius = 18
		"cultist":
			max_hp = 39 + level * 12
			move_speed = 91 + level * 4
			touch_damage = 12 + level
			radius = 19
		"boss":
			max_hp = 570
			move_speed = 105
			touch_damage = 21
			radius = 48
	hp = max_hp

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	var hitbox := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	hitbox.shape = circle
	add_child(hitbox)
	sprite = SpriteAnimHelper.create_actor(kind)
	sprite.scale = Vector2(0.49, 0.49) if kind == "boss" else Vector2(0.41, 0.41)
	var art_baseline := 380.0 if kind == "boss" else 325.0 if kind in ["slime", "cultist"] else 327.0
	var art_halfheight := 202.5 if kind == "boss" else 175.0
	sprite.position.y = -(art_baseline - art_halfheight) * sprite.scale.y
	add_child(sprite)
	if kind in ["cultist", "boss"]:
		attack_timer = 1.7 if kind == "cultist" else 2.4

func _physics_process(delta: float) -> void:
	bob += delta * (6.0 if kind == "wraith" else 4.0)
	action_anim_left = maxf(0.0, action_anim_left - delta)
	damage_flash = maxf(0.0, damage_flash - delta)
	touch_timer = maxf(0.0, touch_timer - delta)
	if hp <= 0.0 or frozen or not is_instance_valid(target):
		velocity = Vector2.ZERO
		return
	if burn_left > 0.0:
		burn_left -= delta
		burn_tick -= delta
		if burn_tick <= 0.0:
			burn_tick = 0.55
			take_damage(burn_amount, global_position - target.global_position, false)
			if hp <= 0.0:
				return
	var to_target: Vector2 = target.global_position - global_position
	var distance: float = to_target.length()
	var toward: Vector2 = to_target.normalized() if distance > 0.1 else Vector2.ZERO
	if kind == "cultist":
		velocity = toward * move_speed if distance > 240 else -toward * (move_speed * 0.45) if distance < 160 else Vector2.ZERO
	elif kind == "boss":
		velocity = toward * move_speed if distance > 128 else Vector2.ZERO
	else:
		velocity = toward * move_speed
	move_and_slide()
	if distance < radius + 20.0 and touch_timer <= 0.0 and target.has_method("take_damage"):
		touch_timer = 0.8
		target.take_damage(touch_damage, toward)
		action_anim_left = 0.30
		_play_enemy_animation("attack")
	if kind == "cultist" or kind == "boss":
		attack_timer -= delta
		if attack_timer <= 0.0:
			attack_timer = 2.6 if kind == "cultist" else 2.45
			action_anim_left = 0.32
			_play_enemy_animation("attack")
			if kind == "cultist":
				ranged_shot.emit(global_position, toward, 12 + floor_level * 2, false)
			else:
				for i in range(10):
					var angle := float(i) * TAU / 10.0 + bob * 0.2
					ranged_shot.emit(global_position, Vector2.from_angle(angle), 15, true)
	if kind == "boss":
		slam_timer -= delta
		if slam_timer <= 0.0 and warning_left < 0.0:
			warning_left = 0.85
			slam_timer = 5.1
		if warning_left >= 0.0:
			warning_left -= delta
			if warning_left < 0.0:
				boss_slam.emit(global_position, 156.0)
	var art_base: float = 380.0 if kind == "boss" else 327.0 if kind == "wraith" else 325.0
	var art_half: float = 202.5 if kind == "boss" else 175.0
	sprite.position.y = -(art_base - art_half) * sprite.scale.y + sin(bob) * (3.0 if kind == "wraith" else 1.2)
	if damage_flash > 0.0:
		_play_enemy_animation("hurt")
	elif action_anim_left > 0.0:
		_play_enemy_animation("attack")
	elif velocity.length() > 8.0:
		_play_enemy_animation("move")
	else:
		_play_enemy_animation("idle")
	sprite.flip_h = toward.x < 0.0
	sprite.modulate = Color(1.5, 1.5, 1.5, 1) if damage_flash > 0 else Color.WHITE
	queue_redraw()

func take_damage(amount: float, knock_direction: Vector2, apply_burn: bool = false) -> void:
	if hp <= 0.0:
		return
	hp = maxf(0.0, hp - amount)
	damage_flash = 0.11
	if apply_burn:
		burn_left = maxf(burn_left, 2.3)
		burn_amount = 5.0
		burn_tick = 0.45
	if hp <= 0.0:
		_die()

func _play_enemy_animation(anim: String) -> void:
	if sprite == null or sprite.animation == anim:
		return
	sprite.play(anim)

func _die() -> void:
	defeated.emit(self, global_position, kind == "boss")
	frozen = true
	collision_layer = 0
	collision_mask = 0
	remove_from_group("enemies")
	_play_enemy_animation("death")
	await sprite.animation_finished
	if is_inside_tree():
		queue_free()

func _draw() -> void:
	draw_set_transform(Vector2(2, 15 if kind != "boss" else 31), 0, Vector2(1.0, 0.34))
	draw_circle(Vector2.ZERO, radius + 9, Color(0, 0, 0, 0.32))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if kind == "boss":
		var c := Color(1, 0.3, 0.2, 0.65) if warning_left >= 0.0 else Color(0.92, 0.31, 0.20, 0.13)
		draw_arc(Vector2.ZERO, 72.0, 0.0, TAU, 64, c, 3.0)
		if warning_left >= 0.0:
			draw_circle(Vector2.ZERO, 156.0 * (1.0 - warning_left * 0.1), Color(1, 0.15, 0.04, 0.12))
			draw_arc(Vector2.ZERO, 156.0, 0.0, TAU, 72, Color(1, 0.4, 0.25, 0.65), 4.0)
		var t := hp / max_hp
		draw_rect(Rect2(-75, -103, 150, 10), Color("16121b"))
		draw_rect(Rect2(-73, -101, 146 * t, 6), Color("f16a49"))
	else:
		if burn_left > 0:
			draw_arc(Vector2.ZERO, radius + 9, 0, TAU, 30, Color("fe8a3e"), 2.0)
		if hp < max_hp:
			draw_rect(Rect2(-20, -36, 40, 5), Color("080b11"))
			draw_rect(Rect2(-19, -35, 38 * hp / max_hp, 3), Color("ef8e73"))
