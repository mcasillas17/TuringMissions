class_name LevelData
extends Resource
## Everything that makes one herding level different from another. Vector2 and Rect2 hold x and z.

@export var bounds := Rect2(-20, -16, 40, 30)
## Leave empty for a level without water.
@export var creek := Rect2()
@export var crossings: Array[Rect2] = []
@export var bridges: Array[Rect2] = []
## One plate per bridge, in the same order.
@export var plates: Array[Vector2] = []
## Middle of the gate opening. The pen extends towards +x.
@export var pen := Vector2.ZERO
@export var rocks: Array[Vector2] = []
@export var turing_start := Vector2.ZERO
@export var sheep_positions: Array[Vector2] = []
## One ribbon color per sheep, in the same order.
@export var sheep_ribbons: Array[Color] = []
@export var trees: Array[Vector2] = []
