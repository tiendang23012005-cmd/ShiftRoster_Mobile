# HRShift – Lượt 1: hướng dẫn chạy (Windows)

## Cần có
- .NET SDK 9 (hoặc VS 2022 17.12 trở lên)
- SQL Server Express/Developer đang chạy
- Flutter bản mới (3.27 trở lên), Android Studio có emulator Android 14
- Bật Developer Mode của Windows; lần đầu cần Internet
- Giải nén vào đường dẫn ngắn, không dấu, cùng ổ với Pub cache (ví dụ C:\dev\HRShiftManagement)

## Chạy
1. Bấm đúp `setup.bat` (chỉ lần đầu). Đợi dòng CAI DAT XONG.
2. Bấm đúp `run-backend.bat`. Swagger: http://localhost:5080/swagger – giữ cửa sổ này mở.
3. Mở emulator (`flutter emulators --launch <id>`), rồi bấm đúp `run-app.bat`.

## Tài khoản mẫu (mật khẩu chung `HrShift@123`, chỉ dùng khi phát triển)
| Vai trò | Email |
|---|---|
| Admin | admin@hrshift.local |
| HR | hr@hrshift.local |
| Nhân viên | nv1@hrshift.local, nv2@hrshift.local |

## Kiểm thử trước khi đẩy
1. Đăng nhập đúng cả 3 vai trò; sai mật khẩu phải báo lỗi.
2. Đăng ký mới → đăng nhập báo "đang chờ duyệt" → HR vào tab Tài khoản, duyệt → đăng nhập được.
3. Swagger: gọi GET /api/users khi chưa Authorize → 401; dùng token của nv1 → 403. (Lấy token từ /api/auth/login, dán vào nút Authorize.)
4. Khóa một tài khoản → tài khoản đó không đăng nhập được.
5. Trong `mobile`: `flutter analyze` và `flutter test`.
6. Clone trên máy khác rồi chạy `setup.bat`.

## Đẩy Git (đặt tên nhánh theo mục B1)
    git init
    git checkout -b main
    git add . && git commit -m "chore: init repo"
    git remote add origin <URL repo của nhóm>
    git push -u origin main
    git checkout -b develop && git push -u origin develop
    git checkout -b feature/tien-nen-tang
Lệnh trên đã đưa toàn bộ code vào main. Nếu nhóm muốn review qua PR: ở bước đầu chỉ `git add README.md .gitignore`, rồi commit phần còn lại trên nhánh feature, push và mở PR vào develop.

Chạy `setup.bat` trước khi commit để có `HRShift.sln`, thư mục `Migrations` và thư mục `android`; cả ba cần được commit.

## Lỗi thường gặp
- Sai tên SQL Server: `setup.bat -SqlServer ".\SQLEXPRESS"`
- App báo không kết nối được: kiểm tra cửa sổ backend còn chạy.
- Điện thoại thật: chạy backend với `--urls http://0.0.0.0:5080`, mở cổng 5080 trên firewall, chạy app với `--dart-define=API_BASE_URL=http://<IP-máy-tính>:5080/api`.
