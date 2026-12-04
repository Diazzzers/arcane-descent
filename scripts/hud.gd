extends CanvasLayer
## ARCANE DESCENT v0.4: non-instant wave starts and illustrated three-card draft.
signal upgrade_selected(id: String)
signal next_wave_requested()
signal restart_requested()
signal card_hovered()

const C_TEXT := Color("f9f0e6")
const C_MUTED := Color("a9a4a7")
const C_GOLD := Color("f9c67b")
const C_AMBER := Color("f48b49")
const C_DARK := Color("16141d")

var ui_root: Control
var overlay: Control
var health_label: Label
var health_fill: ProgressBar
var floor_label: Label
var enemy_label: Label
var skills_label: Label
var banner: Label
var banner_timer: float = 0.0
var player: Node
var objective_label: Label
var map_overlay: Control
var minimap_label: Label

func _ready() -> void:
    ui_root = Control.new()
    ui_root.name = "Interface"
    ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(ui_root)
    var hp_panel := _panel(ui_root, Vector2(19, 16), Vector2(352, 81), Color("17141de8"), Color("7e4d38"))
    _text(hp_panel, "АРКАНИСТ   /   МАГ ОГНЯ", Vector2(18, 9), 15, C_GOLD)
    health_label = _text(hp_panel, "110 / 110", Vector2(254, 11), 14, C_TEXT)
    health_fill = ProgressBar.new()
    health_fill.position = Vector2(18, 48)
    health_fill.size = Vector2(316, 17)
    health_fill.show_percentage = false
    health_fill.max_value = 110
    health_fill.value = 110
    health_fill.add_theme_stylebox_override("background", _style(Color("2d2530"), Color("534039"), 5, 1))
    health_fill.add_theme_stylebox_override("fill", _style(Color("dd6641"), Color.TRANSPARENT, 5, 0))
    hp_panel.add_child(health_fill)
    var status := _panel(ui_root, Vector2(394, 16), Vector2(492, 81), Color("17141de8"), Color("7e4d38"))
    floor_label = _text(status, "ВОЛНА 01 / 05", Vector2(17, 11), 23, C_GOLD)
    enemy_label = _text(status, "ПРОТИВНИКОВ: 0", Vector2(265, 19), 14, C_TEXT)
    _text(status, "ЗАЧИСТКА  /  НАГРАДА  /  ПЕРЕДЫШКА", Vector2(19, 54), 12, C_MUTED)
    var logo := _panel(ui_root, Vector2(1003, 16), Vector2(260, 81), Color("17141de8"), Color("7e4d38"))
    _text(logo, "A R C A N E", Vector2(49, 12), 20, C_GOLD)
    _text(logo, "D E S C E N T    /    v 0.5", Vector2(31, 50), 11, C_MUTED)
    var hotkeys := _panel(ui_root, Vector2(163, 675), Vector2(958, 37), Color("17141df0"), Color("7e4d38"))
    skills_label = _text(hotkeys, "ЛКМ  ОГНЕННЫЙ ШАР", Vector2(15, 8), 13, C_TEXT)
    banner = _text(ui_root, "", Vector2(313, 112), 22, C_GOLD)
    banner.custom_minimum_size.x = 655
    banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    banner_timer = 0.0
    # Dynamic objective + compact floor progress, kept away from the fight area.
    objective_label = _text(ui_root, "", Vector2(160, 181), 16, C_GOLD)
    objective_label.custom_minimum_size.x = 960
    objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var map_box := _panel(ui_root, Vector2(1022, 111), Vector2(238, 55), Color("17141de0"), Color("7e4d38"))
    minimap_label = _text(map_box, "ЗАЛ 1 / 4     [M] КАРТА", Vector2(11, 14), 16, C_GOLD)

func _process(delta: float) -> void:
    if is_instance_valid(player) and player.has_method("cooldown_description"):
        skills_label.text = String(player.call("cooldown_description"))
    if banner_timer > 0.0:
        banner_timer -= delta
        if banner_timer <= 0.0:
            banner.hide()

func attach_player(p: Node) -> void:
    player = p

func set_health(current: float, maximum: float) -> void:
    if not is_instance_valid(health_fill):
        return
    health_fill.max_value = maximum
    health_fill.value = current
    health_label.text = "%d / %d" % [ceili(current), ceili(maximum)]

func set_status(wave_number: int, remaining: int) -> void:
    floor_label.text = "ВОЛНА %02d / 05" % wave_number
    enemy_label.text = "ПРОТИВНИКОВ: %d" % remaining

func show_banner(message: String) -> void:
    banner.text = message
    banner.show()
    banner_timer = 2.4

func set_room_progress(floor_index: int, room_index: int) -> void:
    if not is_instance_valid(minimap_label):
        return
    if floor_index == 1:
        minimap_label.text = "ЗАЛ %d / 4     [M] КАРТА" % room_index
    else:
        minimap_label.text = "ЭТАЖ %d / 5     [M] КАРТА" % floor_index

func set_objective(message: String) -> void:
    if is_instance_valid(objective_label):
        objective_label.text = message

func show_room_rest(next_room: int, room_name: String) -> void:
    _remove_overlay()
    overlay = _make_overlay("RoomRest", false)
    var card := _panel(overlay, Vector2(356, 445), Vector2(570, 200), Color("17131bf1"), Color("c88a55"))
    card.add_theme_stylebox_override("panel", _card_style(Color("e9a76e")))
    _title(card, "КОМНАТА ЗАЧИЩЕНА!", Vector2(32, 18), 22, C_GOLD, 510)
    _title(card, "Ты можешь отдохнуть и прогуляться.", Vector2(35, 58), 15, C_MUTED, 500)
    var start := _button(card, "ВОЙТИ В ЗАЛ %02d — %s    [ENTER]" % [next_room, room_name], Vector2(32, 100), Vector2(506, 58))
    start.add_theme_font_size_override("font_size", 17)
    start.pressed.connect(func(): next_wave_requested.emit())
    _title(card, "Или подойди к сияющему порталу справа и нажми E", Vector2(28, 166), 12, Color("968f96"), 520)
    show_banner("ПЕРЕДЫШКА   /   ОТКРЫТ СЛЕДУЮЩИЙ ЗАЛ")

func toggle_floor_map() -> void:
    if is_instance_valid(map_overlay):
        map_overlay.hide()
        map_overlay.queue_free()
        map_overlay = null
        return
    map_overlay = Control.new()
    map_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    ui_root.add_child(map_overlay)
    var shade := ColorRect.new()
    shade.color = Color(0.02, 0.015, 0.025, 0.94)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_overlay.add_child(shade)
    _title(map_overlay, "ЭТАЖ 01 — ЧЕТЫРЕ ЗАЛА", Vector2(320, 36), 29, C_GOLD, 640)
    var pic := TextureRect.new()
    pic.texture = load("res://assets/rooms/floor_01_overview.jpg") as Texture2D
    pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    pic.position = Vector2(80, 106)
    pic.size = Vector2(1120, 485)
    pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
    map_overlay.add_child(pic)
    _title(map_overlay, "1  ВХОД      2  БОЕВАЯ АРЕНА      3  СОКРОВИЩНИЦА      4  ЭЛИТНЫЙ ЗАЛ", Vector2(84, 599), 16, C_TEXT, 1110)
    var done := _button(map_overlay, "ЗАКРЫТЬ КАРТУ  [M]", Vector2(500, 647), Vector2(280, 50))
    done.pressed.connect(toggle_floor_map)

func show_upgrades(options: Array, finished_wave: int) -> void:
    _remove_overlay()
    overlay = _make_overlay("UpgradeScreen", true)
    _title(overlay, "ВОЛНА %02d ПРОЙДЕНА" % finished_wave, Vector2(370, 53), 16, C_GOLD, 540)
    _title(overlay, "ВЫБЕРИ СВОЮ НОВУЮ СИЛУ", Vector2(210, 93), 33, C_TEXT, 860)
    _title(overlay, "Одну карту можно забрать с собой в следующую волну", Vector2(283, 150), 16, C_MUTED, 714)
    for i in range(options.size()):
        var opt: Dictionary = options[i]
        var rarity: String = String(opt.get("rarity", "РЕДКОЕ"))
        var rarity_color := _rarity_color(rarity)
        var x: float = 112.0 + float(i) * 359.0
        var card := _panel(overlay, Vector2(x, 206), Vector2(337, 390), Color("201b27"), rarity_color)
        card.name = "Card_%d" % i
        card.add_theme_stylebox_override("panel", _card_style(rarity_color))
        var top_line := ColorRect.new()
        top_line.color = rarity_color
        top_line.position = Vector2(17, 12)
        top_line.size = Vector2(303, 3)
        top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
        card.add_child(top_line)
        _text(card, "✦  %s" % rarity, Vector2(20, 25), 14, rarity_color)
        var icon_panel := _panel(card, Vector2(28, 59), Vector2(281, 142), Color("0c0d18"), Color("573f38"))
        var icon := TextureRect.new()
        icon.texture = load("res://assets/cards/%s.png" % String(opt["id"])) as Texture2D
        icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        icon.position = Vector2(23, 3)
        icon.size = Vector2(235, 136)
        icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        icon_panel.add_child(icon)
        var card_name := _text(card, String(opt["name"]), Vector2(16, 214), 20, C_TEXT)
        card_name.custom_minimum_size.x = 305
        card_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var desc := _text(card, String(opt["description"]), Vector2(23, 252), 14, Color("c4b8b4"))
        desc.custom_minimum_size = Vector2(290, 58)
        desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var choose := _button(card, "ВЗЯТЬ ЭТУ СИЛУ", Vector2(22, 322), Vector2(293, 49))
        choose.pressed.connect(_on_upgrade_choice.bind(String(opt["id"])))
        choose.mouse_entered.connect(_on_card_hover.bind(card,rarity_color,true))
        choose.mouse_exited.connect(_on_card_hover.bind(card,rarity_color,false))
        card.modulate.a = 0.0
        card.position.y += 27.0
        var tw := create_tween().set_parallel(true)
        tw.tween_property(card, "modulate:a", 1.0, 0.34).set_delay(0.06 + i*0.11)
        tw.tween_property(card, "position:y", 206.0, 0.47).set_delay(0.06+i*0.11).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    _title(overlay, "ПОСЛЕ ВЫБОРА ТЫ СМОЖЕШЬ ОТДОХНУТЬ — ВОЛНА НЕ НАЧНЁТСЯ АВТОМАТИЧЕСКИ", Vector2(184, 621), 13, C_MUTED, 915)

func show_rest(next_wave: int) -> void:
    _remove_overlay()
    overlay = _make_overlay("RestCorner", false)
    var card := _panel(overlay, Vector2(367, 441), Vector2(546, 218), Color("17131bf1"), Color("c88a55"))
    card.add_theme_stylebox_override("panel", _card_style(Color("e9a76e")))
    _title(card, "ПЕРЕДЫШКА ПЕРЕД ВОЛНОЙ %02d" % next_wave, Vector2(33, 20), 22, C_GOLD, 480)
    _title(card, "Врагов больше нет. Прогуляйся по арене и подготовься.", Vector2(31, 66), 14, C_MUTED, 490)
    var start := _button(card, "НАЧАТЬ ВОЛНУ %02d    [ENTER]" % next_wave, Vector2(73, 110), Vector2(401, 60))
    start.add_theme_font_size_override("font_size", 19)
    start.pressed.connect(func(): next_wave_requested.emit())
    _title(card, "Волна начнётся только после твоего решения", Vector2(61, 182), 12, Color("968f96"), 434)
    show_banner("МАГИЯ УСИЛЕНА  //  МОЖНО ОТДОХНУТЬ")

func show_finish(victory: bool, reached_wave: int) -> void:
    _remove_overlay()
    overlay = _make_overlay("FinishScreen", true)
    var card := _panel(overlay, Vector2(320, 158), Vector2(640, 405), Color("17141e"), Color("e1a66d"))
    _title(card, "A R C A N E  D E S C E N T", Vector2(85, 43), 18, C_GOLD, 470)
    _title(card, "СТРАЖ ПЕПЛА ПОВЕРЖЕН" if victory else "МАГИЯ УГАСЛА", Vector2(58, 113), 29, C_TEXT, 520)
    _title(card, "Все пять волн пройдены!" if victory else "Ты добрался до волны %d. Попробуй новую сборку магии." % reached_wave, Vector2(35, 192), 16, C_MUTED, 565)
    var again := _button(card, "НАЧАТЬ НОВЫЙ ЗАБЕГ    [R]", Vector2(145, 270), Vector2(350, 62))
    again.pressed.connect(func(): restart_requested.emit())

func _on_card_hover(card: Panel, rarity_color: Color, entering: bool) -> void:
    if not is_instance_valid(card):
        return
    var t := create_tween().set_parallel(true)
    t.tween_property(card, "scale", Vector2.ONE * (1.024 if entering else 1.0), 0.14)
    if entering:
        card_hovered.emit()

func _on_upgrade_choice(id: String) -> void:
    _remove_overlay()
    upgrade_selected.emit(id)

func clear_overlay() -> void:
    _remove_overlay()

func _remove_overlay() -> void:
    if is_instance_valid(overlay):
        overlay.hide()
        overlay.queue_free()
        overlay = null

func _make_overlay(name: String, darken: bool) -> Control:
    var root := Control.new()
    root.name = name
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui_root.add_child(root)
    if darken:
        var dim := ColorRect.new()
        dim.color = Color(0.018, 0.013, 0.027, 0.91)
        dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        dim.mouse_filter = Control.MOUSE_FILTER_STOP
        root.add_child(dim)
    return root

func _rarity_color(rarity: String) -> Color:
    if rarity == "ЛЕГЕНДАРНОЕ":
        return Color("f5ba59")
    if rarity == "ЭПИЧЕСКОЕ":
        return Color("c79afa")
    return Color("7abddf")

func _title(parent: Control, message: String, pos: Vector2, size_font: int, color_value: Color, width: float) -> Label:
    var label := _text(parent, message, pos, size_font, color_value)
    label.custom_minimum_size.x = width
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    return label

func _panel(parent: Control, pos: Vector2, dimensions: Vector2, bg: Color, stroke: Color) -> Panel:
    var panel := Panel.new()
    panel.position = pos
    panel.size = dimensions
    panel.pivot_offset = dimensions * 0.5
    panel.add_theme_stylebox_override("panel", _style(bg, stroke, 13, 1))
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(panel)
    return panel

func _text(parent: Control, message: String, pos: Vector2, size_font: int, color_value: Color) -> Label:
    var label := Label.new()
    label.text = message
    label.position = pos
    label.add_theme_font_size_override("font_size", size_font)
    label.add_theme_color_override("font_color", color_value)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(label)
    return label

func _button(parent: Control, message: String, pos: Vector2, dimensions: Vector2) -> Button:
    var btn := Button.new()
    btn.text = message
    btn.position = pos
    btn.size = dimensions
    btn.focus_mode = Control.FOCUS_NONE
    btn.add_theme_font_size_override("font_size", 15)
    btn.add_theme_color_override("font_color", Color("20151a"))
    btn.add_theme_color_override("font_hover_color", Color("20151a"))
    btn.add_theme_color_override("font_pressed_color", Color("20151a"))
    btn.add_theme_stylebox_override("normal", _style(Color("eab16d"), Color("fbe1ac"), 10, 1))
    btn.add_theme_stylebox_override("hover", _style(Color("ffd194"), Color("fff3d3"), 10, 2))
    btn.add_theme_stylebox_override("pressed", _style(Color("d98d4b"), Color("fff0c6"), 10, 1))
    parent.add_child(btn)
    return btn

func _card_style(color_value: Color) -> StyleBoxFlat:
    var s := _style(Color("211b27"), color_value, 16, 2)
    s.shadow_color = Color(0, 0, 0, 0.42)
    s.shadow_size = 14
    return s

func _style(bg: Color, border: Color, corner_radius: int, width: int) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.border_color = border
    s.set_border_width_all(width)
    s.set_corner_radius_all(corner_radius)
    return s
