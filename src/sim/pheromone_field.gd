class_name PheromoneField
extends RefCounted
## Three scent channels (A, B, C) on the world grid, stored interleaved so the view can
## upload them as one RGB texture: data[cell * 3 + channel].
##
## Evaporation is lazy. Instead of fading every cell every tick, the stored numbers stay
## and one global factor shrinks: real value = stored * scale. New scent is stored divided
## by the scale. When the scale gets tiny the whole grid is rescaled once.
## Diffusion works on one row per tick, so a full pass takes a few seconds.

const CHANNELS: int = 3
## Per tick. Half of a trail is gone after about twelve seconds at 60 ticks per second.
const EVAPORATION: float = 0.99904
const DIFFUSION: float = 0.12
const RENORMALIZE_BELOW: float = 0.001
const NOISE_FLOOR: float = 0.0005

var width: int = 0
var height: int = 0
var data: PackedFloat32Array = PackedFloat32Array()
var scale: float = 1.0

var _row: int = 0
var _channel: int = 0


func _init(grid_width: int, grid_height: int) -> void:
	width = grid_width
	height = grid_height
	data.resize(width * height * CHANNELS)


## Real strength of a channel in a cell.
func value(cell: int, channel: int) -> float:
	return data[cell * CHANNELS + channel] * scale


## Adds scent, limited to cap.
func deposit(cell: int, channel: int, amount: float, cap: float) -> void:
	var index: int = cell * CHANNELS + channel
	data[index] = minf(data[index] + amount / scale, cap / scale)


func clear() -> void:
	data.fill(0.0)
	scale = 1.0


## Removes all scent from the cells where mask is not zero (rain on flooded ground).
func clear_where(mask: PackedByteArray, mask_value: int) -> void:
	for cell: int in mini(mask.size(), width * height):
		if mask[cell] == mask_value:
			var index: int = cell * CHANNELS
			data[index] = 0.0
			data[index + 1] = 0.0
			data[index + 2] = 0.0


## One tick: evaporation for everything, diffusion for one row of one channel.
func step(blocked: PackedByteArray) -> void:
	scale *= EVAPORATION
	if scale < RENORMALIZE_BELOW:
		renormalize()
	_diffuse_row(blocked)


## Bakes the scale into the stored numbers. Real values do not change.
func renormalize() -> void:
	var floor_value: float = NOISE_FLOOR
	for index: int in data.size():
		var real: float = data[index] * scale
		data[index] = real if real > floor_value else 0.0
	scale = 1.0


func total(channel: int) -> float:
	var sum: float = 0.0
	for cell: int in width * height:
		sum += data[cell * CHANNELS + channel]
	return sum * scale


func _diffuse_row(blocked: PackedByteArray) -> void:
	_channel += 1
	if _channel >= CHANNELS:
		_channel = 0
		_row += 1
		if _row >= height - 1:
			_row = 1
	if _row < 1:
		_row = 1
	var channel: int = _channel
	var row_stride: int = width * CHANNELS
	var keep: float = 1.0 - DIFFUSION
	var share: float = DIFFUSION * 0.25
	var base: int = _row * width
	for x: int in range(1, width - 1):
		var cell: int = base + x
		if blocked[cell] != 0:
			continue
		var index: int = cell * CHANNELS + channel
		var center: float = data[index]
		var around: float = (
			data[index - CHANNELS]
			+ data[index + CHANNELS]
			+ data[index - row_stride]
			+ data[index + row_stride]
		)
		if center == 0.0 and around == 0.0:
			continue
		data[index] = center * keep + around * share
