# Quản lý khách hàng và kiểm thử tích hợp – Quân

## 4.2d. Thủ tục thêm khách hàng

sp_them_khach_hang nhận họ tên, số điện thoại tùy chọn và trả mã khách qua tham số INOUT p_ma_khach. Sau khi bỏ khoảng trắng ở hai đầu, thủ tục từ chối tên NULL hoặc rỗng. Số điện thoại bỏ trống được lưu dưới dạng NULL để nhiều khách có thể cùng chưa cung cấp số.

Thủ tục dùng INSERT ... ON CONFLICT trên ràng buộc uq_khach_hang_sdt để tránh hai giao dịch đồng thời ghi cùng một số. RETURNING trả mã của dòng vừa thêm. Khi có xung đột, thủ tục báo lỗi 23505.

```sql
BEGIN;
CALL sp_them_khach_hang('Nguyễn An', NULL, NULL);
ROLLBACK;
```

## 4.4d. Trigger chặn xóa khách hàng

Trước mỗi lần DELETE trên khach_hang, trg_chan_xoa_khach_hang tra cứu hoa_don theo OLD.ma_khach. Nếu tìm thấy bất kỳ hóa đơn nào, kể cả hóa đơn đã hủy, trigger báo Q0001 để giữ lịch sử giao dịch. Nếu không có hóa đơn, hàm trả OLD để cho phép xóa. Khóa ngoại vẫn bảo vệ tính toàn vẹn tham chiếu.

## Phụ lục kiểm thử

Chạy theo database/README.md trên PostgreSQL 18. Kết quả dưới đây lấy từ docs/kiem_thu.txt sau khi phục hồi. Các ca KH01–KH06 chạy trong một giao dịch được hoàn tác. KH05 kiểm tra đúng mã lỗi của trigger để tránh nhầm với lỗi khóa ngoại.

| Ca | Thao tác | Mong đợi | Thực tế |
|---|---|---|---|
| KH01 | Thêm khách hợp lệ | Trả mã và lưu đúng tên, số | Đạt, mã 61 |
| KH02 | Tên toàn khoảng trắng | Từ chối | Đạt, 22023 |
| KH03 | Số trùng có khoảng trắng đầu | Từ chối | Đạt, 23505 |
| KH04 | Xóa khách vừa tạo | Xóa được | Đạt |
| KH05 | Xóa khách đã có hóa đơn | Trigger chặn | Đạt, Q0001 |
| KH06 | Bỏ qua số và nhập số trắng | Hai khách có số NULL | Đạt |

### Tích hợp và phục hồi

Bản thử nghiệm ghép main 6b73ad0 (schema và dữ liệu của Trâm) với SQL của Huyền a42f182, Linh 4873b5c, Lũy 42517ae, Phúc 9eecdf2 và Sang f686adb. Các kịch bản A/B/C chạy trong cùng giao dịch thử. A tạo hóa đơn 227, B bị chặn khi yêu cầu 500 đơn vị trong khi chỉ còn 80, C hủy hóa đơn 227 và hoàn 35 đơn vị của 3 mặt hàng.

Bản sao lưu custom được tạo trước kiểm thử. Sau pg_restore sang cơ sở dữ liệu trống, số dòng khớp ở cả 6 bảng gồm 20 danh mục, 40 hàng hóa, 60 khách hàng, 220 hóa đơn, 660 chi tiết và 80 phiếu nhập. Danh sách 4 thủ tục, 8 hàm (gồm 4 hàm trigger) và 4 trigger cũng khớp. Xem docs/doi_chieu.txt. Cột thứ hai là số dòng với bảng và giá trị 1 nếu đối tượng có mặt với các mục còn lại.
