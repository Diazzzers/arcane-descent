extends RefCounted
## Loads the cropped hand-selected frames from the original sprite atlases.
## All sprites use centered per-frame canvases so animation does not jump in place.
const ANIMATIONS := {
    "mage": {"idle_down":6,"idle_up":6,"idle_side":6,"walk_down":8,"walk_up":8,"walk_side":8,"cast_down":10,"cast_up":10,"cast_side":10,"dash":6},
    "slime": {"idle":4,"move":4,"attack":5,"hurt":3,"death":5},
    "wraith": {"idle":4,"move":4,"attack":5,"hurt":3,"death":5},
    "cultist": {"idle":4,"move":4,"attack":5,"hurt":3,"death":5},
    "boss": {"idle":4,"move":4,"attack":5,"hurt":3,"death":5}
}

static func create_actor(actor_name: String) -> AnimatedSprite2D:
    var animated := AnimatedSprite2D.new()
    var sprite_frames := SpriteFrames.new()
    var cfg: Dictionary = ANIMATIONS.get(actor_name, {})
    for name in cfg.keys():
        var animation_name: String = str(name)
        sprite_frames.add_animation(animation_name)
        sprite_frames.set_animation_speed(animation_name, _speed(animation_name))
        sprite_frames.set_animation_loop(animation_name, not (animation_name.begins_with("cast") or animation_name in ["attack", "hurt", "death"]))
        var count: int = int(cfg[name])
        for frame in range(count):
            var filepath: String = "res://assets/animations/%s/%s_%02d.png" % [actor_name, animation_name, frame]
            var tex: Texture2D = load(filepath) as Texture2D
            if tex != null:
                sprite_frames.add_frame(animation_name, tex)
    animated.sprite_frames = sprite_frames
    animated.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR # AI art has natural micro-shading; avoids hard glimmer
    animated.animation = "idle_down" if actor_name == "mage" else "idle"
    animated.play()
    return animated

static func _speed(animation_name: String) -> float:
    if animation_name.begins_with("walk") or animation_name == "move":
        return 12.0
    if animation_name.begins_with("cast") or animation_name == "attack":
        return 19.0
    if animation_name == "dash":
        return 22.0
    if animation_name == "hurt":
        return 12.0
    if animation_name == "death":
        return 11.0
    return 7.5
