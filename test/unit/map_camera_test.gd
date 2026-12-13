extends GdUnitTestSuite
## MapCamera: zoom keeps the point under the cursor, the view never leaves the map.

const WINDOW: Vector2 = Vector2(960.0, 600.0)


func _moved(camera: MapCamera) -> MapCamera:
	camera.snap()
	return camera


func test_window_keeps_the_ratio_of_the_map() -> void:
	var camera: MapCamera = MapCamera.new(Vector2(96.0, 60.0))
	assert_vector(camera.window(Vector2(2000.0, 600.0)).size).is_equal_approx(
		WINDOW, Vector2.ONE * 0.01
	)
	var tall: Rect2 = camera.window(Vector2(960.0, 900.0))
	assert_vector(tall.size).is_equal_approx(WINDOW, Vector2.ONE * 0.01)
	assert_float(tall.position.y).is_equal_approx(150.0, 0.01)


func test_points_go_there_and_back() -> void:
	var camera: MapCamera = MapCamera.new()
	camera.look_at(Vector2(30.0, 20.0), 2.0)
	camera.snap()
	var at: Vector2 = camera.from_map(Vector2(33.0, 22.0), WINDOW)
	assert_vector(camera.to_map(at, WINDOW)).is_equal_approx(
		Vector2(33.0, 22.0), Vector2.ONE * 0.001
	)
	var rect: Rect2 = camera.map_rect(WINDOW)
	assert_vector(rect.position).is_equal_approx(
		camera.from_map(Vector2.ZERO, WINDOW), Vector2.ONE * 0.01
	)


func test_zoom_keeps_the_point_under_the_cursor() -> void:
	var camera: MapCamera = MapCamera.new()
	var cursor: Vector2 = Vector2(400.0, 260.0)
	var before: Vector2 = camera.to_map(cursor, WINDOW)
	camera.zoom_at(cursor, WINDOW, 2.0)
	_moved(camera)
	assert_bool(camera.is_zoomed()).is_true()
	assert_vector(camera.to_map(cursor, WINDOW)).is_equal_approx(before, Vector2.ONE * 0.01)


func test_view_never_leaves_the_map() -> void:
	var camera: MapCamera = MapCamera.new()
	for factor: float in [0.01, 100.0, 0.5]:
		camera.zoom_at(Vector2.ZERO, WINDOW, factor)
		for push: Vector2 in [Vector2(9999.0, 9999.0), Vector2(-9999.0, -9999.0)]:
			camera.pan(push, WINDOW)
			_moved(camera)
			assert_float(camera.zoom).is_between(MapCamera.MIN_ZOOM, MapCamera.MAX_ZOOM)
			var rect: Rect2 = camera.map_rect(WINDOW)
			assert_bool(rect.grow(0.01).encloses(Rect2(Vector2.ZERO, WINDOW))).is_true()


func test_update_glides_and_comes_to_rest() -> void:
	var camera: MapCamera = MapCamera.new()
	assert_bool(camera.update(0.016)).is_false()
	camera.look_at(Vector2(20.0, 20.0), 3.0)
	assert_bool(camera.update(0.016)).is_true()
	assert_float(camera.zoom).is_between(MapCamera.MIN_ZOOM, 3.0)
	for step: int in 200:
		camera.update(0.016)
	assert_float(camera.zoom).is_equal(3.0)
	assert_bool(camera.update(0.016)).is_false()
	camera.reset()
	assert_bool(camera.is_zoomed()).is_false()
