extends Resource
class_name LevelConfig

## Mã định danh và tên hiển thị của màn chơi
@export var level_id: int = 1
@export var level_name: String = "Màn 1: Khởi Đầu Brainrot"

## Danh sách các đợt Wave trong màn này
@export var waves: Array[WaveConfig] = []
