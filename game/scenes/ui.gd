class_name UI
## Colours, fonts and small factories shared by every screen.

const CREAM := Color("f6e2b8")
const GOLD := Color("ffbe45")
const RED := Color("e8402f")
const TEAL := Color("35c7b8")
const INK := Color("0a1c22")
const RUST := Color("5a2115")
const DISPLAY := preload("res://fonts/BowlbyOneSC-Regular.ttf")
const BODY := preload("res://fonts/BarlowSemiCondensed-SemiBold.ttf")
const BOLD := preload("res://fonts/BarlowSemiCondensed-Bold.ttf")

static var _glow: GradientTexture2D


static func label(text: String, size: int, color := CREAM, font: Font = DISPLAY, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func put(parent: Node, c: Control, rect: Rect2) -> Control:
	parent.add_child(c)
	c.position = rect.position
	c.size = rect.size
	# wrapped labels only know their real height once they have been laid out at this width
	if c is Label: c.set_deferred("size", rect.size)
	return c


static func patch(tex: Texture2D, margin: int) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = tex
	n.patch_margin_left = margin
	n.patch_margin_right = margin
	n.patch_margin_top = margin
	n.patch_margin_bottom = margin
	return n


static func picture(tex: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Soft round light, drawn additively for bulbs, sparks and lanterns.
static func glow() -> GradientTexture2D:
	if _glow == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	return _glow


static func additive() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


static func number(n: float) -> String:
	var s := str(int(round(n)))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(-3)
	return s + out


static func mult(n: float) -> String:
	return str(int(n)) if is_equal_approx(n, roundf(n)) else "%.1f" % n


static func pop(c: Control, amount := 1.25, time := 0.25) -> void:
	c.pivot_offset = c.size / 2
	var t := c.create_tween()
	c.scale = Vector2.ONE * amount
	t.tween_property(c, "scale", Vector2.ONE, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
