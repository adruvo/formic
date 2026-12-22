class_name CardArt
extends RefCounted
## Card icons drawn with lines and circles, so the game ships without image files.
## Everything is drawn inside a square of side `size` centered on `center`.


static func kind_color(card: int) -> Color:
	var channel: int = Cards.channel(card)
	if channel >= 0:
		return Palette.trail(channel)
	if Cards.kind(card) == Cards.Kind.ACTION:
		return Palette.card_action()
	return Palette.card_condition()


static func draw(canvas: CanvasItem, card: int, center: Vector2, size: float, ink: Color) -> void:
	var u: float = size * 0.5
	var accent: Color = kind_color(card).darkened(0.25)
	var food: Color = Color("5e9e1f")
	var foe: Color = Color("8a4fd6")
	match card:
		Cards.C_CARRYING:
			ant(canvas, center + Vector2(-0.2, 0.15) * u, u * 0.55, ink)
			canvas.draw_circle(center + Vector2(0.55, -0.35) * u, u * 0.3, food, true, -1.0, true)
		Cards.C_NOT_CARRYING:
			ant(canvas, center + Vector2(-0.2, 0.15) * u, u * 0.55, ink)
			canvas.draw_arc(
				center + Vector2(0.55, -0.35) * u, u * 0.28, 0.0, TAU, 20, food, 2.5, true
			)
			_line(canvas, center, u, Vector2(0.3, -0.1), Vector2(0.8, -0.6), ink)
		Cards.C_SEES_FOOD:
			_eye(canvas, center + Vector2(-0.25, 0.0) * u, u * 0.6, ink)
			canvas.draw_circle(center + Vector2(0.65, 0.0) * u, u * 0.26, food, true, -1.0, true)
		Cards.C_SEES_ENEMY:
			_eye(canvas, center + Vector2(-0.25, 0.0) * u, u * 0.6, ink)
			_spiky(canvas, center + Vector2(0.65, 0.0) * u, u * 0.28, foe)
		Cards.C_AT_NEST:
			_nest(canvas, center + Vector2(0.0, 0.3) * u, u * 0.8, ink)
		Cards.C_SMELLS_A, Cards.C_SMELLS_B, Cards.C_SMELLS_C:
			for wave: int in 3:
				var x: float = (float(wave) - 1.0) * 0.5
				canvas.draw_arc(
					center + Vector2(x, 0.25) * u,
					u * 0.3,
					PI * 1.1,
					PI * 1.9,
					10,
					accent,
					4.0,
					true
				)
				canvas.draw_arc(
					center + Vector2(x, -0.3) * u,
					u * 0.3,
					PI * 0.1,
					PI * 0.9,
					10,
					accent,
					4.0,
					true
				)
		Cards.C_HUNGRY:
			canvas.draw_arc(center, u * 0.62, 0.6, TAU - 0.6, 24, ink, 4.0, true)
			_line(canvas, center, u, Vector2(0.0, 0.0), Vector2(0.5, 0.36), ink)
			_line(canvas, center, u, Vector2(0.0, 0.0), Vector2(0.5, -0.36), ink)
			canvas.draw_circle(center + Vector2(0.75, 0.0) * u, u * 0.14, food, true, -1.0, true)
		Cards.C_CHANCE:
			var box: Rect2 = Rect2(center - Vector2(u, u) * 0.6, Vector2(u, u) * 1.2)
			canvas.draw_rect(box, ink, false, 4.0)
			for pip: Vector2 in [Vector2(-0.3, -0.3), Vector2.ZERO, Vector2(0.3, 0.3)]:
				canvas.draw_circle(center + pip * u, u * 0.12, ink, true, -1.0, true)
		Cards.C_STOCK_LOW:
			canvas.draw_rect(
				Rect2(center + Vector2(-0.45, -0.92) * u, Vector2(0.9, 1.2) * u), ink, false, 4.0
			)
			canvas.draw_rect(
				Rect2(center + Vector2(-0.33, -0.08) * u, Vector2(0.66, 0.25) * u), food
			)
		Cards.C_STORM:
			canvas.draw_circle(center + Vector2(-0.25, -0.25) * u, u * 0.35, ink, true, -1.0, true)
			canvas.draw_circle(center + Vector2(0.25, -0.3) * u, u * 0.42, ink, true, -1.0, true)
			var bolt: PackedVector2Array = PackedVector2Array()
			for point: Vector2 in [
				Vector2(0.1, 0.0),
				Vector2(-0.25, 0.5),
				Vector2(0.0, 0.5),
				Vector2(-0.15, 0.95),
				Vector2(0.35, 0.3),
				Vector2(0.1, 0.3)
			]:
				bolt.append(center + point * u)
			canvas.draw_colored_polygon(bolt, Color("d99a00"))
		Cards.C_FAR, Cards.C_SCOUT, Cards.C_HURT, Cards.C_BARRIER, Cards.A_DIG, Cards.A_BRIDGE:
			_later_card(canvas, card, center, u, ink)
		Cards.A_WANDER:
			var path: PackedVector2Array = PackedVector2Array()
			for step: int in 9:
				var t: float = float(step) / 8.0
				path.append(center + Vector2(-0.75 + t * 1.3, sin(t * TAU * 1.25) * 0.45) * u)
			canvas.draw_polyline(path, ink, 4.0, true)
			_head(canvas, path[8], path[8] - path[7], u * 0.35, ink)
		Cards.A_GRAB:
			canvas.draw_circle(center + Vector2(0.0, 0.4) * u, u * 0.3, food, true, -1.0, true)
			_arrow(canvas, center, u, Vector2(0.0, 0.05), Vector2(0.0, -0.8), ink)
		Cards.A_DROP:
			canvas.draw_circle(center + Vector2(0.0, 0.45) * u, u * 0.3, food, true, -1.0, true)
			_arrow(canvas, center, u, Vector2(0.0, -0.85), Vector2(0.0, -0.05), ink)
		Cards.A_GO_HOME:
			_nest(canvas, center + Vector2(0.3, 0.35) * u, u * 0.6, ink)
			_arrow(canvas, center, u, Vector2(-0.85, -0.6), Vector2(-0.1, -0.05), ink)
		Cards.A_FOLLOW_A, Cards.A_FOLLOW_B, Cards.A_FOLLOW_C:
			_line(
				canvas,
				center,
				u,
				Vector2(-0.8, 0.45),
				Vector2(0.8, -0.45),
				Color(accent, 0.55),
				9.0
			)
			_arrow(canvas, center, u, Vector2(-0.6, 0.34), Vector2(0.75, -0.42), ink)
		Cards.A_ATTACK:
			canvas.draw_arc(
				center + Vector2(-0.1, 0.0) * u, u * 0.6, -1.9, -0.2, 14, ink, 5.0, true
			)
			canvas.draw_arc(center + Vector2(-0.1, 0.0) * u, u * 0.6, 0.2, 1.9, 14, ink, 5.0, true)
			_spiky(canvas, center + Vector2(0.55, 0.0) * u, u * 0.26, foe)
		Cards.A_FLEE:
			_spiky(canvas, center + Vector2(0.55, 0.0) * u, u * 0.28, foe)
			_arrow(canvas, center, u, Vector2(0.15, 0.0), Vector2(-0.85, 0.0), ink)
		Cards.M_LAY_A, Cards.M_LAY_B, Cards.M_LAY_C:
			var drop: PackedVector2Array = PackedVector2Array()
			drop.append(center + Vector2(0.0, -0.85) * u)
			for step: int in 13:
				var angle: float = -0.5 + float(step) / 12.0 * (PI + 1.0)
				drop.append(center + Vector2(cos(angle) * 0.42, 0.2 + sin(angle) * 0.42) * u)
			canvas.draw_colored_polygon(drop, accent)
			for dot: int in 3:
				canvas.draw_circle(
					center + Vector2(-0.6 + float(dot) * 0.6, 0.85) * u, u * 0.09, accent
				)


## Cards of chapters 4 to 7.
static func _later_card(
	canvas: CanvasItem, card: int, center: Vector2, u: float, ink: Color
) -> void:
	var clay: Color = Color("a5552c")
	var water: Color = Color("2f86b8")
	match card:
		Cards.C_FAR:
			_nest(canvas, center + Vector2(-0.72, 0.5) * u, u * 0.42, ink)
			for dot: int in 3:
				var at: Vector2 = center + Vector2(-0.2 + float(dot) * 0.24, 0.26 - 0.2 * dot) * u
				canvas.draw_circle(at, u * 0.07, ink, true, -1.0, true)
			ant(canvas, center + Vector2(0.72, -0.5) * u, u * 0.38, ink)
		Cards.C_SCOUT:
			ant(canvas, center + Vector2(-0.15, 0.3) * u, u * 0.55, ink)
			var flag: PackedVector2Array = PackedVector2Array()
			for point: Vector2 in [Vector2(0.4, -0.95), Vector2(1.0, -0.7), Vector2(0.4, -0.4)]:
				flag.append(center + point * u)
			_line(canvas, center, u, Vector2(0.4, -0.95), Vector2(0.4, 0.2), ink)
			canvas.draw_colored_polygon(flag, Color("d9463d"))
		Cards.C_HURT:
			ant(canvas, center + Vector2(-0.1, 0.25) * u, u * 0.6, ink)
			var red: Color = Color("d9463d")
			_line(canvas, center, u, Vector2(0.3, -0.6), Vector2(0.9, -0.6), red, u * 0.24)
			_line(canvas, center, u, Vector2(0.6, -0.9), Vector2(0.6, -0.3), red, u * 0.24)
		Cards.C_BARRIER:
			for row: int in 3:
				for column: int in 2:
					var shift: float = 0.0 if row % 2 == 0 else -0.28
					var corner: Vector2 = Vector2(-0.5 + column * 0.54 + shift, -0.98 + row * 0.4)
					canvas.draw_rect(Rect2(center + corner * u, Vector2(0.48, 0.33) * u), clay)
			_line(canvas, center, u, Vector2(-0.95, 0.4), Vector2(0.95, 0.4), water, 5.0)
		Cards.A_DIG:
			canvas.draw_circle(center + Vector2(0.45, 0.1) * u, u * 0.6, clay, true, -1.0, true)
			canvas.draw_circle(
				center + Vector2(0.12, 0.1) * u, u * 0.36, Palette.CARD_FACE, true, -1.0, true
			)
			ant(canvas, center + Vector2(-0.35, 0.1) * u, u * 0.5, ink)
		Cards.A_BRIDGE:
			for wave: int in 3:
				var from: Vector2 = center + Vector2(-0.6 + float(wave) * 0.6, 0.12) * u
				canvas.draw_arc(from, u * 0.32, PI * 0.1, PI * 0.9, 10, water, 4.5, true)
			ant(canvas, center + Vector2(-0.42, -0.35) * u, u * 0.44, ink)
			ant(canvas, center + Vector2(0.52, -0.35) * u, u * 0.44, ink)


static func _line(
	canvas: CanvasItem,
	center: Vector2,
	u: float,
	from: Vector2,
	to: Vector2,
	color: Color,
	width: float = 4.0
) -> void:
	canvas.draw_line(center + from * u, center + to * u, color, width, true)


static func _arrow(
	canvas: CanvasItem, center: Vector2, u: float, from: Vector2, to: Vector2, color: Color
) -> void:
	_line(canvas, center, u, from, to, color)
	_head(canvas, center + to * u, (to - from) * u, u * 0.38, color)


static func _head(
	canvas: CanvasItem, tip: Vector2, direction: Vector2, size: float, color: Color
) -> void:
	var forward: Vector2 = direction.normalized()
	var side: Vector2 = forward.orthogonal() * size * 0.55
	var points: PackedVector2Array = PackedVector2Array(
		[
			tip + forward * size * 0.4,
			tip - forward * size * 0.6 + side,
			tip - forward * size * 0.6 - side
		]
	)
	canvas.draw_colored_polygon(points, color)


static func ant(canvas: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	canvas.draw_circle(at + Vector2(-0.6, 0.0) * size, size * 0.42, color, true, -1.0, true)
	canvas.draw_circle(at, size * 0.28, color, true, -1.0, true)
	canvas.draw_circle(at + Vector2(0.5, 0.0) * size, size * 0.3, color, true, -1.0, true)
	for leg: int in 3:
		var x: float = (float(leg) - 1.0) * 0.3 * size
		canvas.draw_line(
			at + Vector2(x, -0.6 * size), at + Vector2(x, 0.6 * size), color, 2.0, true
		)


static func _eye(canvas: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	canvas.draw_arc(at + Vector2(0.0, 0.55) * size, size, PI * 1.2, PI * 1.8, 14, color, 4.0, true)
	canvas.draw_arc(at + Vector2(0.0, -0.55) * size, size, PI * 0.2, PI * 0.8, 14, color, 4.0, true)
	canvas.draw_circle(at, size * 0.3, color, true, -1.0, true)


static func _nest(canvas: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	var mound: PackedVector2Array = PackedVector2Array()
	for step: int in 13:
		var angle: float = PI + float(step) / 12.0 * PI
		mound.append(at + Vector2(cos(angle), sin(angle) * 0.8) * size)
	canvas.draw_colored_polygon(mound, color)
	canvas.draw_circle(
		at + Vector2(0.0, -0.12) * size, size * 0.26, Palette.CARD_FACE, true, -1.0, true
	)


static func _spiky(canvas: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in 12:
		var radius: float = size * (1.35 if step % 2 == 0 else 0.75)
		points.append(at + Vector2.RIGHT.rotated(TAU * float(step) / 12.0) * radius)
	canvas.draw_colored_polygon(points, color)
