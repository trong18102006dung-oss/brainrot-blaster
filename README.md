# 🎮 Brainrot Blaster / Meme Cannon - Starter Prototype (Godot 4.7)

Dự án mẫu được cấu hình và kiểm thử tương thích 100% với **Godot 4.7 (Godot v4.7.2-stable)**. Đã tích hợp sẵn toàn bộ cơ chế vật lý nảy quái, phân tách quái, ụ súng kéo cảm ứng (Touch Offset / Mouse Drag), hệ thống đợt (Waves), nhặt tiền Doge coin và giao diện Thắng / Thua / Hồi sinh.

---

## 📁 Cấu trúc thư mục dự án

```text
brainrot-blaster/
├── project.godot               # Cấu hình dự án cho Godot 4.7 (9:16 dọc 720x1280, hỗ trợ cả chuột & cảm ứng)
├── assets/                     # Đồ họa vector SVG sẵn có
│   ├── cannon.svg              # Ụ súng & bánh xe arcade
│   ├── bullet.svg              # Đạn laze năng lượng
│   ├── rock_cat.svg            # Quái vật tròn Banana Cat meme
│   ├── coin.svg                # Đồng tiền Doge Coin
│   └── shield.svg              # Vòng tròn khiên bảo vệ
├── scenes/                     # Các scene Godot 4.7
│   ├── main.tscn               # Màn chơi chính (Level 1) + UI Game Over, Victory
│   ├── player_cannon.tscn      # Ụ súng người chơi
│   ├── brainrot_rock.tscn      # Quái nảy tưng tưng & phân tách
│   ├── bullet.tscn             # Tia đạn
│   └── coin.tscn               # Tiền vàng rơi
└── scripts/                    # Toàn bộ mã nguồn GDScript chuẩn Godot 4.7
    ├── main.gd                 # Quản lý Waves, tính điểm, Win/Loss
    ├── player_cannon.gd        # Di chuyển mượt, bắn đạn, va chạm, hồi sinh
    ├── brainrot_rock.gd        # Trọng lực nghịch, đập sàn nảy, chia nhỏ (split)
    ├── bullet.gd               # Bay thẳng lên, trừ HP quái
    └── coin.gd                 # Rơi nảy nhẹ, bay về túi người chơi
```

---

## 🚀 Cách mở và chạy dự án trong Godot 4.7

1. Mở **Godot Engine 4.7** (`Godot_v4.7.2-stable_win64.exe` trên Desktop của bạn).
2. Nhấn nút **Import** (Nhập dự án).
3. Duyệt tìm đến thư mục:
   `C:\Users\Admin\.gemini\antigravity\scratch\brainrot-blaster`
4. Chọn file `project.godot` và nhấn **Import & Edit**.
5. Nhấn **F5** (hoặc nút Play góc trên bên phải) để chạy ngay màn chơi `main.tscn`!

---

## 🕹️ Cách điều khiển khi chơi thử

* **Chuột trên PC (hoặc Màn hình cảm ứng Mobile):** 
  * Nhấn giữ chuột trái và kéo ngang ở bất kỳ đâu trên nửa dưới màn hình để di chuyển ụ súng (cơ chế Relative Drag không bị che tầm nhìn).
  * Ụ súng tự động xả đạn liên tục khi bạn đang giữ chuột / chạm màn hình.
* **Bàn phím PC:**
  * Phím `A` / `D` hoặc mũi tên `←` / `→` để di chuyển.
