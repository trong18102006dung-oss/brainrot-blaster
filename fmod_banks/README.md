# FMOD Banks cho Brainrot Blaster (FMOD Studio 2.03.06)

Plugin `addons/fmod` (`utopia-rise/fmod-gdextension 6.1.0-4.5.0`) và `FmodBridge` đã được cài đặt & nối sẵn vào game.

## 1. Tải & cấu hình FMOD Studio
1. Tải **FMOD Studio 2.03.06** tại: https://www.fmod.com/download (đăng nhập tài khoản FMOD miễn phí).
2. Trong FMOD Studio vào **Edit → Preferences → Build**:
   - **Built banks output directory**: trỏ tới thư mục `fmod_banks/` của dự án (`Desktop` cho PC, thêm platform `Mobile` cho Android).
   - Ấn **F7 (Build)** để xuất `Master.strings.bank` và `Master.bank` vào `fmod_banks/Desktop/` (và `fmod_banks/Mobile/`).

## 2. Danh sách Event FMOD game tự động gọi (`SoundManager` / `BrainrotRock`)
Khi nhân vật xuất hiện (`spawn`) hoặc bị tiêu diệt (`pop`, tùy chọn thêm hậu tố `_pop`), game sẽ tự phát đúng Event tương ứng nếu có trong `.bank`:

| Nhân vật | Event xuất hiện (Spawn) | Event nổ (tùy chọn) |
|---|---|---|
| Tung Tung Tung Sahur | `event:/Creatures/tungtung` | `event:/Creatures/tungtung_pop` |
| Chimpanzini Bananini | `event:/Creatures/chimpanzini` | `event:/Creatures/chimpanzini_pop` |
| Bombardino Crocodillo | `event:/Creatures/bombardino` | `event:/Creatures/bombardino_pop` |
| Brr Brr Patapim | `event:/Creatures/brrpatapim` | `event:/Creatures/brrpatapim_pop` |
| Tralalero Tralala | `event:/Creatures/tralalero` | `event:/Creatures/tralalero_pop` |
| Cappuccino Assassino | `event:/Creatures/cappuccino` | `event:/Creatures/cappuccino_pop` |
| Bombini Gusini | `event:/Creatures/bombini` | `event:/Creatures/bombini_pop` |
| Boneca Ambalabu | `event:/Creatures/boneca` | `event:/Creatures/boneca_pop` |
| Burbaloni Luliloli | `event:/Creatures/burbaloni` | `event:/Creatures/burbaloni_pop` |
| Frigo Camelo | `event:/Creatures/frigo` | `event:/Creatures/frigo_pop` |
| Lirili Larila | `event:/Creatures/lirili` | `event:/Creatures/lirili_pop` |
| Orangutini Ananasini | `event:/Creatures/orangutini` | `event:/Creatures/orangutini_pop` |
| Trippi Troppi | `event:/Creatures/trippi` | `event:/Creatures/trippi_pop` |
| Udin Din Din Dun | `event:/Creatures/udin` | `event:/Creatures/udin_pop` |

## 3. Bus đồng bộ với thanh trượt Cài đặt Âm thanh
- `bus:/` (Master), `bus:/BGM`, `bus:/SFX` — tự động nhận mức âm lượng và nút Mute trong game.
