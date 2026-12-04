extends Node2D
## Combat -> pick one card -> explore the empty arena -> click Start next wave.
const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const ProjectileScript = preload("res://scripts/projectile.gd")
const EffectScript = preload("res://scripts/effect.gd")

@onready var arena = $Arena
@onready var entities = $Entities
@onready var effects = $FX
@onready var hud = $HUD

var player
var current_floor := 1
var current_room := 1
var reward_phase := ""
var stage_state := "playing" # entry | treasure | playing | upgrade | rest | won | lost
var enemies_alive: Array = []
var rng := RandomNumberGenerator.new()
var run_generation := 0
var spawn_locations: Array[Vector2] = [
    Vector2(465, 485), Vector2(2135, 485), Vector2(465, 1470), Vector2(2135, 1470),
    Vector2(800, 475), Vector2(1805, 475), Vector2(800, 1470), Vector2(1805, 1470),
    Vector2(430, 985), Vector2(2170, 985), Vector2(1040, 440), Vector2(1520, 1485),
    Vector2(580, 1220), Vector2(2030, 1220), Vector2(1080, 1490), Vector2(1515, 475),
    Vector2(905, 740), Vector2(1725, 740), Vector2(905, 1210), Vector2(1730, 1210),
    Vector2(1285, 455), Vector2(1325, 1495), Vector2(600, 755), Vector2(2005, 755)
]

const UPGRADE_DATA := {
    "hands": {"id":"hands", "name":"ОГНЕННЫЕ ЛАДОНИ", "description":"ПКМ: огненные руки обжигают всех врагов перед тобой.", "rarity":"ЭПИЧЕСКОЕ", "symbol":"II"},
    "meteor": {"id":"meteor", "name":"МЕТЕОРИТ", "description":"Q: вызови метеорит по курсору; большой урон по площади.", "rarity":"ЛЕГЕНДАРНОЕ", "symbol":"*"},
    "multishot": {"id":"multishot", "name":"ДВОЙНОЕ ПЛАМЯ", "description":"Выпускай дополнительный огненный снаряд за атаку.", "rarity":"РЕДКОЕ", "symbol":">>"},
    "ember": {"id":"ember", "name":"ВЕЧНЫЕ УГЛИ", "description":"Огненные шары поджигают врагов и наносят периодический урон.", "rarity":"ЭПИЧЕСКОЕ", "symbol":"~"},
    "rapid": {"id":"rapid", "name":"БЫСТРЫЙ КАСТ", "description":"Сокращает паузу между огненными шарами.", "rarity":"РЕДКОЕ", "symbol":"+++"},
    "power": {"id":"power", "name":"СЕРДЦЕ ПЛАМЕНИ", "description":"Увеличивает урон каждого огненного шара на 7.", "rarity":"РЕДКОЕ", "symbol":"+7"},
    "large": {"id":"large", "name":"РАСКАЛЁННЫЙ ШАР", "description":"Огненные шары становятся крупнее, ими проще попасть.", "rarity":"РЕДКОЕ", "symbol":"O"},
    "swift": {"id":"swift", "name":"ШАГ ПЕПЛА", "description":"Увеличивает скорость перемещения мага.", "rarity":"РЕДКОЕ", "symbol":">>"},
    "vitality": {"id":"vitality", "name":"ЖИВОЙ ОГОНЬ", "description":"+32 к максимальному здоровью и лечение на 40.", "rarity":"РЕДКОЕ", "symbol":"+"},
    "healing": {"id":"healing", "name":"ПОЖИРАНИЕ ИСКР", "description":"Каждый побеждённый враг восстанавливает 3 HP.", "rarity":"ЭПИЧЕСКОЕ", "symbol":"HP"},
    "combustion": {"id":"combustion", "name":"ЦЕПНАЯ РЕАКЦИЯ", "description":"Побеждённые враги взрываются и задевают соседей.", "rarity":"ЛЕГЕНДАРНОЕ", "symbol":"**"},
    "dash": {"id":"dash", "name":"ТЕНЕВОЙ РЫВОК", "description":"Снижает время перезарядки рывка (SPACE).", "rarity":"РЕДКОЕ", "symbol":"->"}
}

func _ready() -> void:
    rng.randomize()
    hud.upgrade_selected.connect(_choose_upgrade)
    hud.next_wave_requested.connect(_start_next_wave)
    hud.card_hovered.connect(func(): _play_sound("card_hover"))
    hud.restart_requested.connect(_new_run)
    _new_run()

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey:
        return
    var pressed_key: InputEventKey = event
    if not pressed_key.pressed or pressed_key.echo:
        return
    if pressed_key.keycode == KEY_M:
        hud.toggle_floor_map()
        return
    if pressed_key.keycode == KEY_E and current_floor == 1 and is_instance_valid(player):
        if stage_state == "entry" and player.global_position.distance_to(arena.portal_position()) < 115.0:
            _enter_room(2)
        elif stage_state == "treasure" and player.global_position.distance_to(arena.treasure_position()) < 125.0:
            _open_treasure()
        elif stage_state == "rest" and current_room in [2, 3] and player.global_position.distance_to(arena.portal_position()) < 115.0:
            _start_next_wave()
        return
    if pressed_key.keycode in [KEY_ENTER, KEY_KP_ENTER] and stage_state == "rest":
        _start_next_wave()
        return
    if Input.is_action_just_pressed("restart") and stage_state in ["won", "lost"]:
        _new_run()

func _new_run() -> void:
    run_generation += 1
    hud.clear_overlay()
    _clear_stage(true)
    current_floor = 1
    current_room = 1
    reward_phase = ""
    stage_state = "entry"
    player = PlayerScript.new()
    player.position = Vector2(770, 1020)
    entities.add_child(player)
    player.fireball_cast.connect(_on_fireball)
    player.hands_cast.connect(_on_hands)
    player.meteor_cast.connect(_on_meteor)
    player.dash_cast.connect(_on_dash)
    player.health_changed.connect(hud.set_health)
    player.dead.connect(_on_player_dead)
    hud.attach_player(player)
    hud.set_health(player.hp, player.max_hp)
    _enter_room(1)

func _enter_room(number: int) -> void:
    # A new room means new art, safe spawn, and no projectiles from the previous room.
    _clear_stage(false)
    enemies_alive.clear()
    current_room = number
    arena.set_floor_number(current_floor)
    arena.set_room(number)
    player.position = Vector2(700.0, 1030.0)
    player.velocity = Vector2.ZERO
    player.invulnerable = 1.4
    player.control_enabled = true
    player.spells_enabled = false
    hud.clear_overlay()
    hud.set_room_progress(current_floor, current_room)
    hud.set_status(current_floor, 0)
    match current_room:
        1:
            stage_state = "entry"
            arena.set_portal_open(true)
            hud.show_banner("ЭТАЖ 01   /   ЗАЛ ВХОДА")
            hud.set_objective("Найди сияющий портал справа и нажми E. M — карта.")
        2:
            stage_state = "playing"
            player.spells_enabled = true
            _spawn_first_floor_combat(false)
            hud.show_banner("КОМНАТА 02   /   КРУГ ИСПЫТАНИЙ")
            hud.set_objective("Победи всех врагов, чтобы получить магическое улучшение.")
        3:
            stage_state = "treasure"
            arena.set_shrine_open(true)
            hud.show_banner("КОМНАТА 03   /   СОКРОВИЩНИЦА")
            hud.set_objective("Подойди к голубому знаку у алтаря и нажми E.")
        4:
            stage_state = "playing"
            player.spells_enabled = true
            _spawn_first_floor_combat(true)
            hud.show_banner("КОМНАТА 04   /   ЭЛИТНЫЕ СТРАЖИ")
            hud.set_objective("Последняя битва первого этажа. Одержи победу!")

func _spawn_first_floor_combat(elite: bool) -> void:
    var points := spawn_locations.duplicate()
    points.shuffle()
    var count := 10 if elite else 7
    for i in range(count):
        var enemy_type := "slime"
        if elite:
            enemy_type = "cultist" if i % 4 == 0 else "wraith" if i % 3 == 0 else "slime"
        else:
            enemy_type = "wraith" if i % 4 == 0 else "slime"
        _spawn_enemy(enemy_type, points[i])
        if elite:
            var stronger = enemies_alive.back()
            stronger.max_hp *= 1.6
            stronger.hp = stronger.max_hp
            stronger.move_speed *= 1.08
    hud.set_status(current_floor, enemies_alive.size())
    if elite:
        _play_sound("boss")

func _open_treasure() -> void:
    if stage_state != "treasure":
        return
    arena.set_shrine_open(false)
    reward_phase = "treasure"
    stage_state = "upgrade"
    player.control_enabled = false
    hud.set_objective("Выбери одну награду из сокровищницы.")
    hud.show_upgrades(_draw_upgrades(), current_floor)
    _play_sound("wave_clear")

func _begin_floor() -> void:
    # Floors 2–5 retain the original arena waves and the existing upgrade/rest loop.
    current_room = 2
    stage_state = "playing"
    arena.set_floor_number(current_floor)
    arena.set_room(2)
    hud.set_room_progress(current_floor, 0)
    hud.set_objective("Зачисти арену и выбери магию. M — карта первого этажа.")
    player.position = Vector2(1303, 1030)
    player.velocity = Vector2.ZERO
    player.invulnerable = 1.1
    player.control_enabled = true
    player.spells_enabled = true
    _clear_stage(false)
    enemies_alive.clear()
    if current_floor == 5:
        _spawn_enemy("boss", Vector2(1303, 535))
        for i in range(4):
            _spawn_enemy(["slime", "wraith", "cultist"][i % 3], spawn_locations[i])
        hud.show_banner("ВОЛНА 05  //  СТРАЖ ПЕПЛА")
        _play_sound("boss")
    else:
        var spawn_count := 4 + current_floor * 2
        var points := spawn_locations.duplicate()
        points.shuffle()
        for i in range(spawn_count):
            var enemy_type := "slime"
            if current_floor >= 2 and i % 4 == 0:
                enemy_type = "wraith"
            if current_floor >= 3 and i % 5 == 0:
                enemy_type = "cultist"
            _spawn_enemy(enemy_type, points[i % points.size()])
        hud.show_banner("ВОЛНА %02d  //  НАЧАЛО ЗАЧИСТКИ" % current_floor)
    hud.set_status(current_floor, enemies_alive.size())

func _spawn_enemy(kind: String, point: Vector2) -> void:
    var enemy = EnemyScript.new()
    enemy.configure(kind, current_floor, player)
    enemy.position = point
    entities.add_child(enemy)
    enemy.defeated.connect(_on_enemy_defeated)
    enemy.ranged_shot.connect(_on_enemy_shot)
    enemy.boss_slam.connect(_on_boss_slam)
    enemies_alive.append(enemy)

func _on_fireball(origin: Vector2, aim: Vector2, power: float, count: int, radius: float, burning: bool) -> void:
    if stage_state != "playing":
        return
    for i in range(count):
        var offset := float(i) - (float(count) - 1.0) / 2.0
        var angle := offset * 0.15
        _spawn_projectile(false, origin, aim.rotated(angle), power, radius, burning, player)
    _play_sound("fire")

func _on_hands(origin: Vector2, aim: Vector2, power: float, reach: float) -> void:
    if stage_state != "playing":
        return
    _spawn_effect("cast_circle", origin, 68.0)
    _spawn_effect("hands", origin, reach, aim)
    for enemy in enemies_alive.duplicate():
        if not is_instance_valid(enemy) or enemy.hp <= 0:
            continue
        var delta_pos: Vector2 = enemy.global_position - origin
        if delta_pos.length() <= reach + enemy.radius and delta_pos.normalized().dot(aim) >= 0.40:
            enemy.take_damage(power, aim, true)
    _play_sound("hands")

func _on_meteor(point: Vector2, power: float, radius: float) -> void:
    if stage_state != "playing":
        return
    var spell_floor := current_floor
    var spell_generation := run_generation
    _spawn_effect("cast_circle", player.global_position, 60.0)
    _spawn_effect("meteor_mark", point, radius)
    _play_sound("meteor_charge")
    await get_tree().create_timer(0.72).timeout
    if not is_inside_tree() or stage_state != "playing" or spell_floor != current_floor or spell_generation != run_generation:
        return
    _spawn_effect("meteor_blast", point, radius)
    _play_sound("meteor")
    for enemy in enemies_alive.duplicate():
        if is_instance_valid(enemy) and enemy.hp > 0 and enemy.global_position.distance_to(point) <= radius + enemy.radius:
            enemy.take_damage(power, enemy.global_position - point, true)

func _on_dash(point: Vector2) -> void:
    _spawn_effect("dash", point, 54.0)
    _play_sound("dash")

func _on_enemy_shot(origin: Vector2, aim: Vector2, power: float, boss_bullet: bool) -> void:
    if stage_state == "playing":
        _spawn_projectile(true, origin, aim, power, 12.0 if boss_bullet else 9.0, false, null)

func _on_boss_slam(point: Vector2, radius: float) -> void:
    if stage_state != "playing":
        return
    _spawn_effect("slam", point, radius)
    if is_instance_valid(player) and player.global_position.distance_to(point) < radius + 17.0:
        player.take_damage(27.0, player.global_position - point)
    _play_sound("meteor")

func _spawn_projectile(hostile: bool, at: Vector2, aim: Vector2, power: float, radius: float, burning: bool, source: Node2D) -> void:
    var bullet = ProjectileScript.new()
    bullet.configure(hostile, at, aim, power, radius, burning, source)
    entities.add_child(bullet)

func _spawn_effect(kind: String, at: Vector2, radius: float, direction: Vector2 = Vector2.RIGHT) -> void:
    var effect = EffectScript.new()
    effect.configure(kind, at, radius, direction)
    effects.add_child(effect)

func _on_enemy_defeated(enemy: Node2D, point: Vector2, was_boss: bool) -> void:
    if stage_state != "playing":
        return
    enemies_alive.erase(enemy)
    _spawn_effect("death", point, 42.0 if was_boss else 26.0)
    _play_sound("enemy_down")
    if player.kill_healing > 0:
        player.heal(player.kill_healing)
    if player.explode_on_kill:
        _spawn_effect("meteor_blast", point, 52.0)
        for other in enemies_alive.duplicate():
            if is_instance_valid(other) and other.hp > 0 and other.global_position.distance_to(point) < 60.0:
                other.take_damage(19.0, other.global_position - point, true)
    hud.set_status(current_floor, enemies_alive.size())
    call_deferred("_check_floor_clear")

func _check_floor_clear() -> void:
    if stage_state != "playing" or not enemies_alive.is_empty():
        return
    player.control_enabled = false
    player.spells_enabled = false
    _clear_projectiles()
    if current_floor >= 5:
        stage_state = "won"
        hud.show_finish(true, current_floor)
        _play_sound("victory")
    else:
        stage_state = "upgrade"
        reward_phase = "combat" if current_floor > 1 else "room_%d" % current_room
        hud.show_upgrades(_draw_upgrades(), current_floor)
        hud.set_objective("Зал зачищен! Выбери одну из трёх карт.")
        _play_sound("wave_clear")

func _draw_upgrades() -> Array:
    # First floor always offers the two signature abilities.
    if current_floor == 1 and current_room == 2:
        return [UPGRADE_DATA["hands"], UPGRADE_DATA["meteor"], UPGRADE_DATA["multishot"]]
    var options: Array = []
    if not player.has_hands:
        options.append(UPGRADE_DATA["hands"])
    if not player.has_meteor:
        options.append(UPGRADE_DATA["meteor"])
    var ids: Array = UPGRADE_DATA.keys()
    ids.shuffle()
    for id in ids:
        if options.size() >= 3:
            break
        if id == "ember" and player.can_burn:
            continue
        if id == "combustion" and player.explode_on_kill:
            continue
        if id == "multishot" and player.bolt_count >= 4:
            continue
        if id == "hands" and not player.has_hands:
            continue
        if id == "meteor" and not player.has_meteor:
            continue
        if not options.has(UPGRADE_DATA[id]):
            options.append(UPGRADE_DATA[id])
    return options

func _choose_upgrade(id: String) -> void:
    if stage_state != "upgrade" or not UPGRADE_DATA.has(id):
        return
    player.apply_upgrade(id)
    player.heal(17.0)
    stage_state = "rest"
    player.control_enabled = true
    player.spells_enabled = false
    if current_floor == 1 and current_room in [2, 3]:
        arena.set_portal_open(true)
        var next_room: int = current_room + 1
        var next_name := "СОКРОВИЩНИЦА" if next_room == 3 else "ЗАЛ ЭЛИТНЫХ СТРАЖЕЙ"
        hud.show_room_rest(next_room, next_name)
        hud.set_objective("Пока безопасно! Нажми Enter или найди портал справа (E).")
    else:
        arena.set_portal_open(false)
        hud.show_rest(current_floor + 1)
        hud.set_objective("Передышка: ходи по комнате или нажми Enter для следующего этажа.")
    _play_sound("card_select")

func _start_next_wave() -> void:
    if stage_state != "rest":
        return
    stage_state = "starting"
    hud.clear_overlay()
    if current_floor == 1 and current_room in [2, 3]:
        _enter_room(current_room + 1)
    else:
        current_floor += 1
        _begin_floor()
    _play_sound("next_wave")

func _on_player_dead() -> void:
    if stage_state != "playing":
        return
    stage_state = "lost"
    for enemy in enemies_alive:
        if is_instance_valid(enemy):
            enemy.frozen = true
    _clear_projectiles()
    hud.show_finish(false, current_floor)
    _play_sound("enemy_down")

func _clear_projectiles() -> void:
    for entity in entities.get_children():
        if entity.is_in_group("projectiles"):
            entities.remove_child(entity)
            entity.queue_free()

func _clear_stage(include_player: bool) -> void:
    for entity in entities.get_children():
        if entity != player or include_player:
            entities.remove_child(entity)
            entity.queue_free()
    for fx in effects.get_children():
        effects.remove_child(fx)
        fx.queue_free()
    enemies_alive.clear()

func _play_sound(sound_name: String) -> void:
    var path := "res://assets/sounds/%s.wav" % sound_name
    if not ResourceLoader.exists(path):
        return
    var audio := AudioStreamPlayer.new()
    audio.stream = load(path) as AudioStream
    audio.volume_db = -15.0 if sound_name == "fire" else -12.0 if sound_name == "card_hover" else -8.0
    add_child(audio)
    audio.finished.connect(audio.queue_free)
    audio.play()
