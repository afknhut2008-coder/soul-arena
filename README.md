# SOUL ARENA — Nhánh Build iOS (.ipa) tự động qua GitHub Actions

Nhánh `ios-build` này dùng để GitHub Actions (máy macOS Apple Silicon) tự động biên dịch game **SOUL ARENA** (Godot 4.8) thành file cài đặt iOS không ký (`SOUL-ARENA-iOS.ipa`), hoàn toàn tách biệt với nhánh `main` (bản Web GitHub Pages).

## Cách lấy file `.ipa` và cài lên iPhone từ Windows

1. Mở tab **Actions** trên GitHub: `https://github.com/afknhut2008-coder/soul-arena/actions`
2. Chọn lần chạy mới nhất của **Build iOS IPA (SOUL ARENA)** (đợi khoảng 5–10 phút cho tới khi dấu tích xanh).
3. Kéo xuống mục **Artifacts**, bấm tải **SOUL-ARENA-iOS-IPA** (file `.zip`), rồi **giải nén** để lấy file `SOUL-ARENA-iOS.ipa`.
4. Trên Windows, tải và mở **Sideloadly** (`https://sideloadly.io/`) cùng Apple **iTunes** & **iCloud** (bản cài trực tiếp từ web Apple, không dùng Microsoft Store).
5. Cắm iPhone vào máy tính bằng cáp USB (bấm **Tin cậy / Trust** trên iPhone).
6. Kéo thả file `SOUL-ARENA-iOS.ipa` vào Sideloadly → nhập Apple ID miễn phí → bấm **Start**.
7. Trên iPhone:
   - Vào **Cài đặt → Cài đặt chung → Quản lý VPN & Thiết bị** → chọn tài khoản Apple ID → bấm **Tin cậy**.
   - Vào **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển (Developer Mode)** → bật lên (iPhone sẽ khởi động lại 1 lần).
8. Mở icon **SOUL ARENA** trên màn hình chính và chiến ngay!

> Lưu ý: Tài khoản Apple ID miễn phí có hiệu lực 7 ngày. Hết 7 ngày chỉ cần cắm cáp (hoặc bật Wi-Fi Refresh trong Sideloadly) để ký lại — giữ nguyên toàn bộ dữ liệu game.
