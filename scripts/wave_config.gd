extends Resource
## Параметры волн вынесены из кода, чтобы баланс можно было поменять в Godot.
@export var wave_starts: PackedFloat32Array = [0.0,45.0,90.0]
@export var wave_ends: PackedFloat32Array = [40.0,85.0,130.0]
@export var gap_min: PackedFloat32Array = [2.2,2.6,2.2]
@export var gap_max: PackedFloat32Array = [2.6,2.6,2.8]
@export var heavy_share: PackedFloat32Array = [0.0,0.2,0.35]
@export var entry_pattern: PackedInt32Array = [1,3,1,3,0,2,1,0,3,2]
@export var gates: PackedVector2Array = [Vector2(320,37), Vector2(605,190), Vector2(320,333), Vector2(35,190)]
@export var start_position: Vector2 = Vector2(285,204)
@export var warning_seconds: float = 0.8
@export var max_enemies: int = 12
