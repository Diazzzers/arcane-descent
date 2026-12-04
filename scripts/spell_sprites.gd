extends RefCounted
## AnimatedSprite2D frames cut from the generated magic atlases.
## Each frame uses a fixed transparent canvas to avoid positional jitter.
const COUNTS := {"fireball": 12, "hands": 8, "meteor": 11, "rune": 10}

static func build(effect_name: String, fps: float = 16.0, looping: bool = false) -> AnimatedSprite2D:
	var animation := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.add_animation("play")
	frames.set_animation_speed("play", fps)
	frames.set_animation_loop("play", looping)
	var count: int = int(COUNTS.get(effect_name, 0))
	for index in range(count):
		var path: String = "res://assets/spell_vfx/%s/%02d.png" % [effect_name, index]
		var texture := load(path) as Texture2D
		if texture != null:
			frames.add_frame("play", texture)
	animation.sprite_frames = frames
	animation.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if frames.get_frame_count("play") > 0:
		animation.play("play")
	return animation
