extends Resource
class_name EnemyConfig

## Cấu hình chi tiết cho từng cá thể quái vật trong Wave

@export_enum("Tier 1 (Tung Tung Sahur):1", "Tier 2 (Chimpanzini):2", "Tier 3 (Bombardino):3", "Tier 4 (Brr Patapim):4") var tier: int = 1
@export var creature_id: String = ""
@export_range(1, 999, 1) var hp: int = 15

## Vị trí spawn theo chiều ngang (0.1 = sát trái, 0.5 = giữa màn, 0.9 = sát phải)
@export_range(0.05, 0.95, 0.05) var x_ratio: float = 0.5

## Vận tốc bay ngang ban đầu (âm là bay sang trái, dương là bay sang phải)
@export var initial_vx: float = 100.0

## Vận tốc rơi ban đầu
@export var initial_vy: float = 50.0

## Bội số độ nảy (1.0 = chuẩn, >1.0 = nảy siêu cao, <1.0 = nảy thấp)
@export_range(0.5, 2.5, 0.1) var bounce_multiplier: float = 1.0

## Có phân tách thành quái nhỏ hơn khi chết không?
@export var can_split: bool = true

## Số tiền xu rơi ra (-1 = theo mặc định của Tier, >=0 = chỉ định cụ thể)
@export var custom_loot_coins: int = -1
