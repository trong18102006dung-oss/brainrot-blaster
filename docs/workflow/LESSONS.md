# Lessons Learned (Bài học điều phối agent)

Ghi nhận bài học từ các lỗi thực tế. Desk cập nhật sau mỗi task. Tối đa 40 bài.
Bài học bị vi phạm 2 lần sẽ chuyển thành script kiểm tra tự động hoặc hook.

| Mã | Ngày | Lỗi đã xảy ra | Luật rút ra | Số lần vi phạm |
|---|---|---|---|---|
| L01 | 2026-10-16 | Ví dụ: Worker sửa file binary scene gây conflict | Worker chỉ sửa code text, thao tác scene qua tool chuyên biệt hoặc Desk | 0 |
| L02 | 2026-10-17 | Xoay toàn bộ sprite nhân vật thay vì chỉ xoay bánh xe | Bộ phận quay cơ khí độc lập phải tách riêng node Sprite2D và asset SVG | 0 |
| L03 | 2026-10-17 | Bật cờ wave_in_progress trước khi spawn quái làm auto-clear wave | Cờ trạng thái active chỉ được bật sau khi đối tượng đã spawn xong và vào SceneTree | 0 |
| L04 | 2026-10-17 | Nhân trực tiếp vận tốc khi muốn tăng độ cao nảy H | Độ cao đỉnh nảy H tỉ lệ với v^2, tăng H lên k lần thì vận tốc nhân sqrt(k) | 0 |
| L05 | 2026-10-17 | Tiền/vật phẩm rơi ra ngoài tầm với mép màn hình của nhân vật | Thực thể nhặt được phải có va chạm biên tương ứng với biên di chuyển nhân vật | 0 |
| L06 | 2026-10-19 | Hitbox quái vật nhỏ hơn 30% so với hình ảnh hiển thị | Hitbox collision shape phải lấy trực tiếp từ kích thước bán kính thực của SVG nhân scale | 0 |
| L07 | 2026-10-19 | Xuất APK Godot 4 thiếu etc2_astc và phụ thuộc bộ cài nặng Android Studio | Bật import_etc2_astc trong rendering, tối giản SDK bằng platform-tools + build-tools di động và portable JDK | 0 |
| L08 | 2026-10-23 | Dùng revive shockwave khi restart làm phân tách deferred quái cũ và rò rỉ coroutine | Tách reset_player không gây sát thương, dùng session_id/run_id chặn triệt để zombie coroutine và deferred spawn | 0 |
| L09 | 2026-10-26 | Dùng ảnh texture ngoài (256x256+) trực tiếp làm lệch bán kính hitbox chuẩn | Chuẩn hóa sprite kích thước cố định bằng base_sprite_scale (128/width), bật mipmaps và gắn tween hoạt ảnh theo scale gốc | 0 |
| L10 | 2026-10-26 | Tự động xuất APK sau mỗi task làm chậm nhịp phát triển của Owner | Mặc định chỉ code và test trực tiếp trên Godot Engine/PC; chỉ build APK khi có yêu cầu cụ thể | 0 |
| L11 | 2026-10-26 | Màn hình điện thoại hiện đại (19.5:9, 20:9) bị dải đen khi cố định tỉ lệ 16:9 | Dùng stretch expand + canvas_items, neo ground/player theo viewport dynamic (screen.y - 100) để tràn viền không vệt đen | 0 |
| L12 | 2026-10-26 | Shockwave hồi sinh gọi take_damage làm chết quái bé và tách quái lớn | Hồi sinh chỉ đẩy lùi vận tốc quái (velocity.y = -600) và cấp bất tử cho pháo, tuyệt đối không gây sát thương | 0 |
| L13 | 2026-11-04 | Khai báo Custom Resource mới bị lỗi Parse Error khi chạy script rời | Chạy editor scan cache một lần hoặc dùng ResourceLoader; thiết kế @export_range/enum cho Level Inspector | 0 |

