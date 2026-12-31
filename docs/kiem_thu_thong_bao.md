# Kiểm thử thông báo (Lượt 4 - Nghĩa)

Chạy backend, mở http://localhost:5080/swagger.

## API

| API | Chức năng |
|---|---|
| GET /api/notifications?page=1&pageSize=20&unreadOnly=false | Danh sách của mình, có phân trang (pageSize tối đa 50) |
| GET /api/notifications/unread-count | Số chưa đọc |
| PUT /api/notifications/{id}/read | Đọc một |
| PUT /api/notifications/read-all | Đọc tất cả |

## Các bước thử

Tạo dữ liệu: Employee A gửi đơn nghỉ, HR duyệt, A sẽ nhận thông báo.

| # | Thao tác | Mong đợi | Kết quả |
|---|---|---|---|
| 1 | Gọi danh sách khi chưa đăng nhập | 401 | |
| 2 | A gọi unread-count, so với số mục isRead=false | Bằng nhau | |
| 3 | B gọi PUT /{id}/read với id thông báo của A | 404, thông báo của A vẫn chưa đọc | |
| 4 | B gọi danh sách | Không thấy thông báo của A | |
| 5 | A đọc một thông báo | unread-count giảm 1 | |
| 6 | A đọc tất cả | unread-count = 0 | |
| 7 | pageSize=1 khi có từ 2 thông báo | 1 mục, hasMore=true | |
| 8 | App: kéo xuống, xem badge ở trang chủ | Danh sách và số đúng | |
