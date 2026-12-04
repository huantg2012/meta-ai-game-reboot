extends RefCounted
## Rebuild the solid white model from continuous front and rear surfaces.
const Layout = preload("res://preview/totems/totem_layout.gd")
const WIDTH := 16
const CORE_COUNT := 2400
const FIT_STEPS := 14

static func refine(faces: PackedVector3Array, bounds: AABB) -> Dictionary:
	var low := float(WIDTH-1)*Layout.PITCH.x/bounds.size.x*0.89
	var high := low*1.28
	var spans: Dictionary[Vector2i,Vector2i] = {}
	var surface: Dictionary[Vector2i,Vector2] = {}
	var best_error := CORE_COUNT
	for attempt in FIT_STEPS:
		var scale := (low+high)*0.5
		var estimate := _sample_depths(faces,bounds,scale)
		_refine_front(estimate)
		var candidate: Dictionary[Vector2i,Vector2i] = {}
		var size := 0
		for col: Vector2i in estimate:
			var depth := estimate[col]
			var span := Vector2i(depth.round())
			candidate[col] = span
			size += span.y-span.x+1
		if absi(size-CORE_COUNT) < absi(best_error):
			best_error = size-CORE_COUNT
			spans = candidate
			surface = estimate
		if size == CORE_COUNT: break
		if size < CORE_COUNT: low = scale
		else: high = scale
	if not _fit_edges(spans,surface,best_error): return {}

	var columns: Array[Vector2i] = []
	columns.assign(spans.keys())
	columns.sort_custom(func(a: Vector2i,b: Vector2i) -> bool:
		if a.y != b.y: return a.y < b.y
		return a.x < b.x)
	var sockets: Array[Vector3i] = []
	var occupied := {}
	for col in columns:
		var span := spans[col]
		for z in range(span.x,span.y+1):
			var cell := Vector3i(col.x,col.y,z)
			sockets.append(cell)
			occupied[cell] = true

	var neck := roundi(columns.back().y*0.52)
	var scarf: Array[Vector3i] = []
	for course in 5:
		var rise := course/3
		for cross: Vector2i in [Vector2i(0,0),Vector2i(0,-1),Vector2i(1,0),Vector2i(-1,0),
				Vector2i(1,-1),Vector2i(-1,-1),Vector2i(0,1),Vector2i(-1,1)]:
			var cell := Vector3i(-5-course,neck+rise+cross.x,6-rise+cross.y)
			if not occupied.has(cell): scarf.append(cell)
	return {"sockets":sockets,"extension":scarf,"step":Vector3i(-5,1,-1)}


# Intersect a depth ray through each rack center with the original triangles.
# Sub-cell depth is retained until the build budget and the rack grid are fitted.
static func _sample_depths(faces: PackedVector3Array, bounds: AABB, scale: float) -> Dictionary[Vector2i,Vector2]:
	var base := Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	var grid := faces.duplicate()
	for index in grid.size():
		grid[index] = (grid[index]-base)*scale/Layout.PITCH - Vector3.UP*0.5
	var surface: Dictionary[Vector2i,Vector2] = {}
	for index in range(0,grid.size(),3):
		var a := grid[index]
		var b := grid[index+1]
		var c := grid[index+2]
		var ab := Vector2(b.x-a.x,b.y-a.y)
		var ac := Vector2(c.x-a.x,c.y-a.y)
		var determinant := ab.cross(ac)
		if absf(determinant) <= 0.000001: continue
		var lower := a.min(b).min(c)
		var upper := a.max(b).max(c)
		for y in range(maxi(0,ceili(lower.y)),floori(upper.y)+1):
			var stagger := (float(y % 2)-0.5)*0.44
			for x in range(ceili(lower.x-stagger),floori(upper.x-stagger)+1):
				var delta := Vector2(x+stagger-a.x,y-a.y)
				var u := delta.cross(ac)/determinant
				var v := ab.cross(delta)/determinant
				if u < -0.00001 or v < -0.00001 or u+v > 1.00001: continue
				var z := a.z+u*(b.z-a.z)+v*(c.z-a.z)
				var col := Vector2i(x,y)
				var span: Vector2 = surface.get(col,Vector2(z,z))
				surface[col] = Vector2(minf(span.x,z),maxf(span.y,z))
	return surface


static func _refine_front(surface: Dictionary[Vector2i,Vector2]) -> void:
	var original: Dictionary[Vector2i,Vector2] = surface.duplicate()
	var top := 0
	for col: Vector2i in surface: top = maxi(top,col.y)
	var neck := roundi(top*0.52)
	var beak := roundi(top*0.64)
	for col: Vector2i in original:
		var span := original[col]
		if col.y >= roundi(top*0.73) and absi(col.x) < WIDTH/4:
			var relief := PackedFloat32Array()
			for dy in range(-1,2):
				for dx in range(-1,2):
					var neighbor: Vector2 = original.get(col+Vector2i(dx,dy),span)
					relief.append(neighbor.y)
			relief.sort()
			span.y = maxf(span.x,relief[relief.size()/2])
		if absi(col.y-beak) <= 1 and absi(col.x) <= 2:
			span.y = maxf(span.y,6.8-absi(col.x)*0.7-absi(col.y-beak)*0.85)
		if col.y == neck: span.y += 0.74
		if col.y in range(neck-3,neck) and col.x in [-4,-3]: span.y += 1.1
		surface[col] = span


# Resolve the remaining rounding difference on both surfaces using their
# distance from the sampled white model. Every edit changes a span endpoint.
static func _fit_edges(spans: Dictionary[Vector2i,Vector2i], surface: Dictionary[Vector2i,Vector2], excess: int) -> bool:
	if excess == 0: return true
	var edges: Array[Vector4] = []
	for col: Vector2i in spans:
		var span := spans[col]
		if excess > 0 and span.y-span.x < 2: continue
		var depth := surface[col]
		var back := float(span.x)-depth.x
		var front := depth.y-float(span.y)
		if excess < 0:
			back = 1.0-back
			front = 1.0-front
		edges.append(Vector4(back,col.x,col.y,-1))
		edges.append(Vector4(front,col.x,col.y,1))
	if absi(excess) > edges.size(): return false
	edges.sort()
	for index in absi(excess):
		var edge := edges[index]
		var col := Vector2i(int(edge.y),int(edge.z))
		var span := spans[col]
		if edge.w < 0: span.x += signi(excess)
		else: span.y -= signi(excess)
		spans[col] = span
	return true
