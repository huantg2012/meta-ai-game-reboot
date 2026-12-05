extends RefCounted
## Shared die and brass inlays for the workshop's construction gauge and dedication seal.
const FACE := Color("#10252c")
const INSET := Color("#263f43")
const BRONZE := Color("#796648")
const GOLD := Color("#d9ab68")
const LIGHT := Color("#ffe3a6")
const IVORY := Color("#fff3d4")
const VERDIGRIS := Color("#a9e6d1")
static var impressions := {}
const BADGES := {
	"eye": [
		".............", "....#####....", "..##..#..##..", ".#...###...#.", "#....###....#",
		".#...###...#.", "..##..#..##..", "....#####....", ".............",
	],
	"penguin": [
		".....###.....", "....####....", "....#####....", "....##.......", "...#####.....",
		".#######.#...", ".#.######....", "...######....", "...##..##....",
	],
	"twin_towers": [
		"...#.........", "...##........", "..###....#...", "..###...##...", "..###..###...",
		"..###..###...", "..###..###...", "..###..###...", "..###..###...",
	],
	"cathedral": [
		"...#.....#...", "...#.....#...", "..###...###..", "..###...###..",
		"..####.####..", ".###########.", ".#####.#####.", ".#####.#####.",
		"#############",
	],
}

static func emblem(id: String) -> Texture2D:
	if impressions.has(id): return impressions[id]
	var image := Image.create_empty(28, 24, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var rows: Array = BADGES.get(id, [])
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				image.fill_rect(Rect2i(x * 2, 3 + y * 2, 2, 2), Color.WHITE)
	impressions[id] = ImageTexture.create_from_image(image)
	return impressions[id]

static func cut_plate(c: CanvasItem, box: Rect2, cut: float, fill: Color) -> void:
	var x := box.position.x
	var y := box.position.y
	var r := box.end.x
	var b := box.end.y
	c.draw_colored_polygon(PackedVector2Array([Vector2(x+cut,y),Vector2(r-cut,y),Vector2(r,y+cut),
		Vector2(r,b-cut),Vector2(r-cut,b),Vector2(x+cut,b),Vector2(x,b-cut),Vector2(x,y+cut)]),fill)

static func seal(c: CanvasItem, id: String, center: Vector2, radius: float, opacity := 1.0) -> void:
	var bounds := Rect2(center-Vector2.ONE*radius,Vector2.ONE*2*radius)
	cut_plate(c,bounds,radius*0.52,Color(BRONZE,opacity))
	cut_plate(c,bounds.grow(-1.0),radius*0.50,Color(FACE,opacity))
	cut_plate(c,bounds.grow(-radius*0.17),radius*0.41,Color(GOLD,opacity))
	cut_plate(c,bounds.grow(-radius*0.23),radius*0.37,Color(INSET,opacity))
	var extent := Vector2(1.32,1.15)*radius
	c.draw_texture_rect(emblem(id),Rect2(center-extent*0.5,extent),false,Color(LIGHT,opacity))
	for side in [-1,1]:
		var pin := center+Vector2(0, side*radius*0.77)
		c.draw_rect(Rect2(pin-Vector2.ONE,Vector2(2,2)),Color(IVORY,opacity))
