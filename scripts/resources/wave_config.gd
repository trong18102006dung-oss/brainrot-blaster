extends Resource
class_name WaveConfig

## Tiêu đề thông báo hiển thị khi bắt đầu Wave
@export var wave_title: String = "WAVE 1"

## Chế độ xuất hiện quái
@export_enum("Tất cả cùng lúc (Simultaneous):0", "Lần lượt từng con (Sequential):1") var spawn_mode: int = 0

## Khoảng cách rơi giữa các con nếu chọn chế độ Lần lượt (giây)
@export_range(0.2, 5.0, 0.1) var sequence_interval: float = 0.8

## Thời gian đệm trước khi wave bắt đầu (giây)
@export_range(0.0, 5.0, 0.5) var delay_before_start: float = 1.0

## Danh sách quái vật sẽ xuất hiện trong Wave này
@export var enemies: Array[EnemyConfig] = []
