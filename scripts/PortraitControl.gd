class_name PortraitControl
extends Control

## Displays sepia-toned Valkyria Chronicles-style Library of Congress commander portraits
## from res://assets/portraits/<id>.png inside an 1860s sketchbook brass-and-ink frame.

static var _tex_cache: Dictionary = {}

var commander: Dictionary = {}
var _texture: Texture2D = null

func _init(cmd: Dictionary = {}, min_sz: Vector2 = Vector2(72, 96)) -> void:
	commander = cmd
	custom_minimum_size = min_sz
	_load_portrait_texture()

func set_commander(cmd: Dictionary) -> void:
	commander = cmd
	_load_portrait_texture()
	queue_redraw()

static func get_portrait_texture(commander_id: String) -> Texture2D:
	if commander_id == "":
		return null
	if _tex_cache.has(commander_id):
		return _tex_cache[commander_id]

	var res_path := "res://assets/portraits/%s.png" % commander_id
	var tex: Texture2D = null

	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			tex = loaded

	if tex == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.new()
			if img.load(abs_path) == OK:
				tex = ImageTexture.create_from_image(img)

	if tex != null:
		_tex_cache[commander_id] = tex
	return tex

func _load_portrait_texture() -> void:
	var cid: String = commander.get("id", "")
	_texture = get_portrait_texture(cid)

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	# Warm sketchbook cream backing
	draw_rect(rect, Color(0.96, 0.93, 0.86), true)

	var inner := rect.grow(-3.0)
	if _texture != null:
		# Aspect-fill crop so every portrait fills the 3:4 cabinet card crisply
		var tw := float(_texture.get_width())
		var th := float(_texture.get_height())
		var target_aspect := inner.size.x / maxf(1.0, inner.size.y)
		var src_aspect := tw / maxf(1.0, th)
		var src_rect := Rect2(0, 0, tw, th)
		if src_aspect > target_aspect:
			var new_w := th * target_aspect
			src_rect = Rect2((tw - new_w) * 0.5, 0.0, new_w, th)
		else:
			var new_h := tw / target_aspect
			src_rect = Rect2(0.0, (th - new_h) * 0.25, tw, new_h)
		draw_texture_rect_region(_texture, inner, src_rect, Color.WHITE)
	else:
		# Clean sepia silhouette fallback if an unknown commander id is passed
		var cx := size.x * 0.5
		draw_circle(Vector2(cx, size.y * 0.36), size.x * 0.19, Color(0.45, 0.34, 0.23))
		draw_circle(Vector2(cx, size.y * 0.82), size.x * 0.34, Color(0.32, 0.24, 0.16))

	# Subtle warm sepia cabinet vignette edges & double brass/walnut ink frame
	draw_rect(inner, Color(0.24, 0.16, 0.09, 0.55), false, 1.0)
	draw_rect(rect.grow(-0.8), Color(0.62, 0.48, 0.25), false, 1.8)
	draw_rect(rect, Color(0.18, 0.12, 0.07), false, 1.0)

	# Small antique corner rivets
	var rivet := Color(0.76, 0.61, 0.29)
	for corner in [
		Vector2(4, 4),
		Vector2(size.x - 4, 4),
		Vector2(4, size.y - 4),
		Vector2(size.x - 4, size.y - 4),
	]:
		draw_circle(corner, 1.6, rivet)
