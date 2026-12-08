extends RefCounted

const DARK := Color("#152341")
const CREAM := Color("#fff0cd")
const AMBER := Color("#ffcd79")
const ORANGE := Color("#f99771")
const PINK := Color("#f495b6")
const GREEN := Color("#68ecd1")
const LEAF := Color("#65c994")
const BLUE := Color("#73c7f7")
const PURPLE := Color("#b9a9ff")


static func draw_icon(canvas: Node2D, word: String, at: Vector2, scale: float) -> void:
	canvas.draw_set_transform(at, 0, Vector2.ONE * scale)
	match word:
		"CAT", "DOG", "FOX":
			draw_pet(canvas, word)
		"SUN":
			for index in range(8):
				var ray := Vector2.from_angle(index * TAU / 8.0)
				canvas.draw_line(ray * 32, ray * 45, AMBER, 5, true)
			disk(canvas, 0, 0, 25, AMBER)
			eyes(canvas, -4)
			canvas.draw_arc(Vector2(0, 5), 7, 0, PI, 12, DARK, 2, true)
		"MOON":
			disk(canvas, 0, 0, 35, AMBER)
			disk(canvas, -15, 9, 6, ORANGE)
			disk(canvas, 13, -12, 8, ORANGE)
			disk(canvas, 12, 16, 4, ORANGE)
		"STAR":
			var tips := PackedVector2Array()
			for index in range(10):
				var radius := 43.0 if index % 2 == 0 else 21.0
				tips.append(Vector2.from_angle(index * TAU / 10 - PI / 2) * radius)
			canvas.draw_colored_polygon(tips, AMBER)
			eyes(canvas, 4)
		"BEE", "BUG":
			draw_insect(canvas, word)
		"BAT":
			polygon(canvas, [Vector2(-5, 13), Vector2(-44, -20), Vector2(-36, 15),
				Vector2(-24, 9), Vector2(-19, 24), Vector2(0, 17), Vector2(19, 24),
				Vector2(24, 9), Vector2(36, 15), Vector2(44, -20), Vector2(5, 13)], PURPLE)
			disk(canvas, 0, 0, 17, PURPLE)
			polygon(canvas, [Vector2(-15, -6), Vector2(-12, -23), Vector2(-2, -9),
				Vector2(8, -9), Vector2(14, -23), Vector2(17, -4)], PURPLE)
			eyes(canvas, 1)
		"CUP":
			canvas.draw_arc(Vector2(22, 3), 16, -PI / 2, PI / 2, 20, BLUE, 7, true)
			polygon(canvas, [Vector2(-31, -23), Vector2(25, -23), Vector2(18, 29),
				Vector2(-24, 29)], BLUE)
			canvas.draw_line(Vector2(-30, -22), Vector2(25, -22), CREAM, 6, true)
			disk(canvas, -4, 5, 8, CREAM)
		"HAT":
			polygon(canvas, [Vector2(-30, 15), Vector2(-20, -27), Vector2(20, -27),
				Vector2(30, 15)], PURPLE)
			canvas.draw_line(Vector2(-27, 4), Vector2(27, 4), PINK, 9, true)
			canvas.draw_line(Vector2(-43, 18), Vector2(43, 18), PURPLE, 8, true)
		"BUS":
			canvas.draw_style_box(canvas.box(AMBER, ORANGE, 9), Rect2(-43, -23, 86, 45))
			for column in range(3):
				canvas.draw_rect(Rect2(-34 + column * 23, -13, 18, 14), DARK)
			disk(canvas, -25, 25, 9, DARK)
			disk(canvas, 26, 25, 9, DARK)
			disk(canvas, -25, 25, 3, CREAM)
			disk(canvas, 26, 25, 3, CREAM)
		"FISH":
			polygon(canvas, [Vector2(14, 0), Vector2(40, -22), Vector2(40, 22)], ORANGE)
			disk(canvas, -8, 0, 29, BLUE)
			disk(canvas, -21, -4, 8, CREAM)
			disk(canvas, -22, -4, 4, DARK)
			canvas.draw_arc(Vector2(-3, 1), 16, -0.9, 0.9, 12, CREAM, 2, true)
		"BOAT":
			polygon(canvas, [Vector2(-4, -40), Vector2(-4, 7), Vector2(-36, 7)], CREAM)
			polygon(canvas, [Vector2(1, -36), Vector2(30, 7), Vector2(1, 7)], ORANGE)
			polygon(canvas, [Vector2(-43, 14), Vector2(41, 14), Vector2(28, 31),
				Vector2(-29, 31)], AMBER)
			canvas.draw_line(Vector2(-31, 37), Vector2(31, 37), BLUE, 4, true)
		"DUCK":
			disk(canvas, -8, 13, 27, AMBER)
			disk(canvas, 17, -14, 19, AMBER)
			polygon(canvas, [Vector2(31, -15), Vector2(46, -8), Vector2(31, -4)], ORANGE)
			disk(canvas, 21, -17, 3, DARK)
			canvas.draw_arc(Vector2(-8, 13), 12, 0.1, 2.9, 12, ORANGE, 3, true)
		"FROG":
			disk(canvas, -18, -17, 16, GREEN)
			disk(canvas, 18, -17, 16, GREEN)
			disk(canvas, 0, 6, 31, GREEN)
			disk(canvas, -18, -17, 7, CREAM)
			disk(canvas, 18, -17, 7, CREAM)
			disk(canvas, -18, -17, 3, DARK)
			disk(canvas, 18, -17, 3, DARK)
			canvas.draw_arc(Vector2(0, 6), 15, 0.15, PI - 0.15, 16, DARK, 2, true)
		"CAKE":
			canvas.draw_rect(Rect2(-35, -5, 70, 37), ORANGE)
			canvas.draw_rect(Rect2(-35, -9, 70, 13), PINK)
			canvas.draw_line(Vector2(-33, 16), Vector2(33, 16), CREAM, 4, true)
			canvas.draw_line(Vector2(0, -7), Vector2(0, -26), BLUE, 6, true)
			disk(canvas, 0, -34, 5, AMBER)
		"KITE":
			polygon(canvas, [Vector2(0, -42), Vector2(32, -12), Vector2(0, 18),
				Vector2(-32, -12)], BLUE)
			polygon(canvas, [Vector2(0, -42), Vector2(32, -12), Vector2(0, 18)], PURPLE)
			canvas.draw_polyline(PackedVector2Array([Vector2(0, 18), Vector2(3, 27),
				Vector2(14, 32), Vector2(21, 40)]), CREAM, 2, true)
		"BELL":
			disk(canvas, 0, 30, 8, ORANGE)
			disk(canvas, 0, -25, 9, AMBER)
			polygon(canvas, [Vector2(-16, -24), Vector2(16, -24), Vector2(24, 12),
				Vector2(34, 24), Vector2(-34, 24), Vector2(-24, 12)], AMBER)
			canvas.draw_line(Vector2(-28, 21), Vector2(28, 21), CREAM, 4, true)
		"TREE":
			canvas.draw_line(Vector2(0, 5), Vector2(0, 42), ORANGE, 12, true)
			disk(canvas, -18, -5, 19, LEAF)
			disk(canvas, 18, -5, 19, LEAF)
			disk(canvas, 0, -22, 23, GREEN)
		"TRAIN":
			canvas.draw_rect(Rect2(-36, -13, 69, 34), BLUE)
			canvas.draw_rect(Rect2(-30, -28, 29, 38), PURPLE)
			canvas.draw_rect(Rect2(-24, -21, 15, 12), CREAM)
			canvas.draw_rect(Rect2(19, -23, 9, 13), AMBER)
			disk(canvas, -22, 23, 9, CREAM)
			disk(canvas, 0, 23, 9, CREAM)
			disk(canvas, 22, 23, 9, CREAM)
		"APPLE":
			canvas.draw_line(Vector2(0, -14), Vector2(4, -33), ORANGE, 5, true)
			disk(canvas, 14, -27, 9, LEAF)
			disk(canvas, -12, 7, 21, PINK)
			disk(canvas, 12, 7, 21, PINK)
			disk(canvas, 0, 17, 18, PINK)
		"CLOUD":
			disk(canvas, -24, 6, 17, CREAM)
			disk(canvas, -6, -6, 24, CREAM)
			disk(canvas, 17, -7, 18, CREAM)
			disk(canvas, 28, 9, 15, CREAM)
			canvas.draw_rect(Rect2(-24, 6, 52, 18), CREAM)
		"PLANE":
			polygon(canvas, [Vector2(-43, 9), Vector2(-29, 12), Vector2(-18, 5),
				Vector2(40, 5), Vector2(43, -2), Vector2(33, -8), Vector2(-15, -8),
				Vector2(-30, -19), Vector2(-40, -19)], BLUE)
			polygon(canvas, [Vector2(-8, 1), Vector2(-28, 28), Vector2(-13, 28),
				Vector2(16, 2)], PURPLE)
			disk(canvas, 29, -3, 3, CREAM)
		"WHALE":
			disk(canvas, -7, 11, 28, BLUE)
			polygon(canvas, [Vector2(9, 25), Vector2(25, 13), Vector2(44, 4),
				Vector2(42, -9), Vector2(22, 1), Vector2(15, 7)], BLUE)
			disk(canvas, -22, 7, 3, DARK)
			canvas.draw_line(Vector2(-11, -19), Vector2(-11, -36), CREAM, 3, true)
			disk(canvas, -19, -31, 3, CREAM)
			disk(canvas, -3, -31, 3, CREAM)
		"SPOON":
			canvas.draw_line(Vector2(-30, 29), Vector2(5, -6), BLUE, 10, true)
			disk(canvas, 13, -15, 18, BLUE)
			disk(canvas, 17, -19, 9, CREAM)
		"BANANA":
			canvas.draw_arc(Vector2(-5, -19), 39, 0.2, 2.6, 32, AMBER, 15, true)
			canvas.draw_line(Vector2(33, -9), Vector2(39, -17), LEAF, 6, true)
		"ROCKET":
			polygon(canvas, [Vector2(0, -39), Vector2(14, -15), Vector2(14, 22),
				Vector2(-14, 22), Vector2(-14, -15)], CREAM)
			polygon(canvas, [Vector2(0, -39), Vector2(13, -16), Vector2(-13, -16)], PINK)
			polygon(canvas, [Vector2(-13, 7), Vector2(-27, 26), Vector2(27, 26),
				Vector2(13, 7)], PINK)
			disk(canvas, 0, -2, 8, BLUE)
			polygon(canvas, [Vector2(-9, 28), Vector2(9, 28), Vector2(0, 44)], AMBER)
		"FLOWER":
			canvas.draw_line(Vector2(0, -5), Vector2(0, 39), LEAF, 7, true)
			disk(canvas, 11, 25, 8, LEAF)
			for index in range(6):
				var petal := Vector2.from_angle(index * TAU / 6.0) * 15
				disk(canvas, petal.x, petal.y - 10, 10, PINK)
			disk(canvas, 0, -10, 10, AMBER)
		"TURTLE":
			disk(canvas, -18, 20, 9, LEAF)
			disk(canvas, 14, 20, 9, LEAF)
			disk(canvas, 28, 7, 14, LEAF)
			disk(canvas, -8, 2, 27, GREEN)
			disk(canvas, -8, 2, 13, LEAF)
			disk(canvas, 33, 3, 3, DARK)
		"PENCIL":
			canvas.draw_line(Vector2(-23, 23), Vector2(22, -22), AMBER, 16, true)
			canvas.draw_line(Vector2(18, -18), Vector2(29, -29), PINK, 16, true)
			polygon(canvas, [Vector2(-29, 17), Vector2(-17, 29), Vector2(-38, 38)], CREAM)
			polygon(canvas, [Vector2(-34, 29), Vector2(-30, 33), Vector2(-38, 38)], DARK)
		"RABBIT":
			canvas.draw_line(Vector2(-10, 1), Vector2(-16, -34), CREAM, 14, true)
			canvas.draw_line(Vector2(10, 1), Vector2(16, -34), CREAM, 14, true)
			disk(canvas, 0, 13, 25, CREAM)
			eyes(canvas, 10)
			disk(canvas, 0, 20, 4, PINK)
		"RAINBOW":
			for index in range(4):
				var color: Color = [PINK, AMBER, GREEN, BLUE][index]
				canvas.draw_arc(Vector2(0, 17), 38 - index * 7, PI, TAU, 36, color, 7, true)
			disk(canvas, -34, 18, 8, CREAM)
			disk(canvas, 34, 18, 8, CREAM)
		"BALLOON":
			canvas.draw_line(Vector2(0, 13), Vector2(4, 42), CREAM, 2, true)
			disk(canvas, 0, -9, 25, PINK)
			disk(canvas, -10, -17, 5, CREAM)
			polygon(canvas, [Vector2(0, 11), Vector2(-7, 21), Vector2(7, 21)], PINK)
		"PUMPKIN":
			canvas.draw_line(Vector2(0, -12), Vector2(4, -32), LEAF, 8, true)
			disk(canvas, -17, 8, 19, ORANGE)
			disk(canvas, 17, 8, 19, ORANGE)
			disk(canvas, 0, 8, 22, AMBER)
			disk(canvas, 0, 8, 17, ORANGE)
		"PENGUIN":
			disk(canvas, 0, -16, 22, BLUE)
			disk(canvas, 0, 12, 28, BLUE)
			disk(canvas, 0, 14, 19, CREAM)
			eyes(canvas, -17)
			polygon(canvas, [Vector2(-7, -10), Vector2(7, -10), Vector2(0, 0)], AMBER)
			disk(canvas, -13, 34, 6, AMBER)
			disk(canvas, 13, 34, 6, AMBER)
		"ELEPHANT":
			disk(canvas, -21, 0, 20, PURPLE)
			disk(canvas, 21, 0, 20, PURPLE)
			disk(canvas, 0, -1, 26, BLUE)
			canvas.draw_arc(Vector2(10, 20), 12, 0, PI, 18, BLUE, 12, true)
			eyes(canvas, -5)
		"UMBRELLA":
			canvas.draw_line(Vector2(0, -25), Vector2(0, 25), CREAM, 5, true)
			canvas.draw_arc(Vector2(8, 24), 8, 0, PI, 16, CREAM, 5, true)
			var canopy := PackedVector2Array()
			for index in range(21):
				canopy.append(Vector2(0, 3) + Vector2.from_angle(PI + index * PI / 20.0) * 36)
			canvas.draw_colored_polygon(canopy, BLUE)
		"SANDWICH":
			polygon(canvas, [Vector2(-37, 24), Vector2(37, 24), Vector2(37, 6),
				Vector2(-35, -18)], ORANGE)
			canvas.draw_line(Vector2(-34, 7), Vector2(35, 20), LEAF, 8, true)
			polygon(canvas, [Vector2(-37, 4), Vector2(-27, -24), Vector2(38, 9)], CREAM)
		"STARFISH":
			var tips := PackedVector2Array()
			for index in range(10):
				var radius := 40.0 if index % 2 == 0 else 17.0
				tips.append(Vector2.from_angle(index * TAU / 10 - PI / 2) * radius)
			canvas.draw_colored_polygon(tips, ORANGE)
			eyes(canvas, 3)
			disk(canvas, 0, -14, 3, PINK)
			disk(canvas, 15, -4, 3, PINK)
			disk(canvas, -15, -4, 3, PINK)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_pet(canvas: Node2D, word: String) -> void:
	var coat := AMBER if word == "CAT" else ORANGE
	if word == "DOG":
		disk(canvas, -28, -10, 15, ORANGE)
		disk(canvas, 28, -10, 15, ORANGE)
		coat = AMBER
	else:
		polygon(canvas, [Vector2(-30, -8), Vector2(-29, -39), Vector2(-8, -24)], coat)
		polygon(canvas, [Vector2(30, -8), Vector2(29, -39), Vector2(8, -24)], coat)
		polygon(canvas, [Vector2(-25, -17), Vector2(-25, -31), Vector2(-14, -22)], PINK)
		polygon(canvas, [Vector2(25, -17), Vector2(25, -31), Vector2(14, -22)], PINK)
	disk(canvas, 0, 3, 30, coat)
	disk(canvas, -8, 14, 11, CREAM)
	disk(canvas, 8, 14, 11, CREAM)
	eyes(canvas, -5)
	disk(canvas, 0, 10, 4, DARK)
	if word == "CAT":
		for side in [-1, 1]:
			canvas.draw_line(Vector2(side * 18, 9), Vector2(side * 36, 6), DARK, 2, true)
			canvas.draw_line(Vector2(side * 18, 16), Vector2(side * 36, 18), DARK, 2, true)


static func draw_insect(canvas: Node2D, word: String) -> void:
	if word == "BEE":
		disk(canvas, -12, -16, 14, BLUE)
		disk(canvas, 12, -16, 14, BLUE)
		disk(canvas, 0, 9, 25, AMBER)
		canvas.draw_line(Vector2(-20, 19), Vector2(20, 19), DARK, 5, true)
		eyes(canvas, 4)
	else:
		disk(canvas, 0, 11, 27, PINK)
		disk(canvas, 0, -16, 15, CREAM)
		eyes(canvas, -17)
		canvas.draw_line(Vector2(0, -1), Vector2(0, 35), DARK, 3, true)
		for side in [-1, 1]:
			disk(canvas, side * 12, 10, 5, DARK)
			disk(canvas, side * 10, 24, 4, DARK)


static func eyes(canvas: Node2D, y: float) -> void:
	disk(canvas, -9, y, 3, DARK)
	disk(canvas, 9, y, 3, DARK)


static func disk(canvas: Node2D, x: float, y: float, radius: float, color: Color) -> void:
	canvas.draw_circle(Vector2(x, y), radius, color, true, -1, true)


static func polygon(canvas: Node2D, points: Array, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array(points), color)
