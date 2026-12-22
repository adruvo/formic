class_name MapCamera
extends RefCounted
## Smooth zoom and pan over a map that is drawn inside a fixed window. Pure math: the view
## feeds it input and asks where the map lies.

const MIN_ZOOM: float = 1.0
## Cells of rock around the map. The view may cut them off at an edge, never more.
const RIM: float = 3.0
const MAX_ZOOM: float = 4.2
const FOLLOW_SPEED: float = 12.0

## Map size in cells.
var map_size: Vector2 = Vector2(96.0, 60.0)
var zoom: float = MIN_ZOOM
## Map position (cells) in the middle of the window.
var center: Vector2 = Vector2(48.0, 30.0)

var _target_zoom: float = MIN_ZOOM
var _target_center: Vector2 = Vector2(48.0, 30.0)
## Cells the window shows at zoom 1.
var _shown: Vector2 = Vector2(96.0, 60.0)


func _init(size_in_cells: Vector2 = Vector2(96.0, 60.0)) -> void:
	map_size = size_in_cells
	center = map_size * 0.5
	_target_center = center


## The window for the map in the middle of an area. It fills the area as long as only the
## rock around the map is cut off, so there is no empty frame on common screens.
func window(area: Vector2) -> Rect2:
	var core: Vector2 = map_size - Vector2(RIM, RIM) * 2.0
	var room: Vector2 = area.max(Vector2.ONE)
	var fitted: Vector2 = room
	fitted.x = minf(fitted.x, room.y * map_size.x / core.y)
	fitted.y = minf(fitted.y, room.x * map_size.y / core.x)
	return Rect2((room - fitted) * 0.5, fitted)


## Pixels per cell for a window of that size.
func unit(window_size: Vector2) -> float:
	return _base(window_size) * zoom


## Pixels per cell at zoom 1: everything inside the rock is in view and the window is full.
func _base(window_size: Vector2) -> float:
	var core: Vector2 = map_size - Vector2(RIM, RIM) * 2.0
	var base: float = minf(window_size.x / core.x, window_size.y / core.y)
	_shown = window_size / base
	return base


## Where the whole map lies, relative to the top left corner of the window.
func map_rect(window_size: Vector2) -> Rect2:
	var scale_value: float = unit(window_size)
	return Rect2(window_size * 0.5 - center * scale_value, map_size * scale_value)


func to_map(window_point: Vector2, window_size: Vector2) -> Vector2:
	return center + (window_point - window_size * 0.5) / unit(window_size)


func from_map(map_point: Vector2, window_size: Vector2) -> Vector2:
	return window_size * 0.5 + (map_point - center) * unit(window_size)


## Zooms by a factor and keeps the map point under window_point where it is.
func zoom_at(window_point: Vector2, window_size: Vector2, factor: float) -> void:
	var before: float = _target_zoom
	_target_zoom = clampf(_target_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	var offset: Vector2 = (window_point - window_size * 0.5) / _base(window_size)
	_target_center += offset / before - offset / _target_zoom
	_limit()


## Moves the view by screen pixels (dragging the ground).
func pan(pixels: Vector2, window_size: Vector2) -> void:
	_target_center -= pixels / (_base(window_size) * _target_zoom)
	_limit()


func look_at(map_point: Vector2, new_zoom: float) -> void:
	_target_zoom = clampf(new_zoom, MIN_ZOOM, MAX_ZOOM)
	_target_center = map_point
	_limit()


func reset() -> void:
	look_at(map_size * 0.5, MIN_ZOOM)


## Jumps to the target at once (start of a scene, reduced motion).
func snap() -> void:
	zoom = _target_zoom
	center = _target_center


func is_zoomed() -> bool:
	return _target_zoom > MIN_ZOOM * 1.01


## Glides towards the target. Returns true while it still moves.
func update(delta: float) -> bool:
	if absf(zoom - _target_zoom) < 0.0005 and center.distance_to(_target_center) < 0.002:
		if zoom == _target_zoom and center == _target_center:
			return false
		snap()
		return true
	var blend: float = 1.0 - exp(-FOLLOW_SPEED * delta)
	zoom = lerpf(zoom, _target_zoom, blend)
	center = center.lerp(_target_center, blend)
	return true


## The view never leaves the map.
func _limit() -> void:
	var half: Vector2 = (_shown * 0.5 / _target_zoom).min(map_size * 0.5)
	_target_center = _target_center.clamp(half, map_size - half)
