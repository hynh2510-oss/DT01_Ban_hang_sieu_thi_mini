# Hướng dẫn chi tiết công việc của Trâm & Tài liệu bàn giao cho nhóm (DT01)

## 1. Tổng quan vai trò của Trâm trong đề tài DT01

Theo **README nhóm** và **Danh mục đề tài (PDF)**:
- Trâm là **người đặt nền móng đầu tiên** (Thứ tự phụ trách #1 và #3 trong bảng phụ thuộc) cho toàn bộ 6 thành viên còn lại (`Lũy`, `Phúc`, `Sang`, `Linh`, `Huyền`, `Quân`).
- Tất cả tên bảng, tên cột, kiểu dữ liệu, khóa chính/khóa ngoại và dữ liệu mẫu do Trâm chốt sẽ làm chuẩn chung để cả nhóm phát triển thủ tục, hàm, truy vấn, view và trigger mà không bị xung đột.

### Danh sách sản phẩm Trâm phải hoàn thành
1. **CSDL & Mã nguồn SQL:**
   - `database/01_schema.sql`: Thiết kế tối thiểu 6 bảng (`danh_muc`, `hang_hoa`, `khach_hang`, `hoa_don`, `chi_tiet_hoa_don`, `phieu_nhap_kho`), đầy đủ PK, FK, `NOT NULL`, `CHECK`, `UNIQUE`, chỉ mục.
   - `database/02_data.sql`: Dữ liệu mẫu sinh bằng `generate_series` (`danh_muc` ≥ 20 dòng, `khach_hang` ≥ 50 dòng, `hoa_don` ≥ 200 dòng, `hang_hoa` vài chục dòng, `chi_tiet_hoa_don` và `phieu_nhap_kho` khớp tồn kho).
   - `database/05_functions.sql` (phần Trâm): Hàm `fn_ton_kho(p_ma_hang INT)` khai báo `STABLE`, có `-- Tac gia: Đoàn Thùy Thảo Trâm`.
   - `database/06_triggers.sql` (phần Trâm): Trigger `trg_tru_kho` + hàm trigger `trg_fn_tru_kho()` (`AFTER INSERT ON chi_tiet_hoa_don`), có `-- Tac gia: Đoàn Thùy Thảo Trâm`.
   - `database/07_tests.sql` (phần Trâm): Tối thiểu 2 ca kiểm thử/đối tượng (hợp lệ và vi phạm), chạy được và ghi lại kết quả thực tế.
2. **Thiết kế trực quan:**
   - `erd/database_erd.png`: Sơ đồ thực thể kết hợp (ERD) đầy đủ 6 bảng, khóa chính, khóa ngoại, kiểu dữ liệu và bản số (cardinality).
3. **Báo cáo viết (Times New Roman 13, A4):**
   - **Mục 3:** Thiết kế CSDL (ERD, lược đồ quan hệ, ràng buộc toàn vẹn).
   - **Mục 4.3c:** Trình bày hàm `fn_ton_kho` (mục đích, quy tắc R, mã nguồn + giải thích, bảng kiểm thử).
   - **Mục 4.4b:** Trình bày trigger `trg_tru_kho` (mục đích, quy tắc R, mã nguồn + giải thích, bảng kiểm thử).
4. **Quy trình Git & Vấn đáp cuối kỳ:**
   - Làm việc trên branch `feature/tram-schema-data`, gửi Pull Request sớm để cả nhóm lấy schema chuẩn.
   - Chuẩn bị giải thích và chỉnh sửa trực tiếp các câu lệnh trong `fn_ton_kho` và `trg_fn_tru_kho` khi giảng viên vấn đáp (tiêu chí 8 — 1,0 điểm cá nhân).

---

## 2. Hợp đồng Schema & Thông tin bàn giao cho từng thành viên

Khi Trâm gửi `01_schema.sql` và `02_data.sql` cho nhóm, hãy nhắn rõ các quy ước sau:

### Bảng và cột chuẩn
| Bảng | Khóa chính | Các cột chính | Ràng buộc quan trọng |
|---|---|---|---|
| `danh_muc` | `ma_danh_muc` | `ten_danh_muc`, `mo_ta`, `ngay_tao` | `ten_danh_muc` `NOT NULL`, `UNIQUE`, không rỗng |
| `hang_hoa` | `ma_hang` | `ten_hang`, `ma_danh_muc`, `don_vi_tinh`, `don_gia`, `ton_kho`, `ngay_tao` | `don_gia > 0`, `ton_kho >= 0`, `ten_hang UNIQUE` |
| `khach_hang` | `ma_khach` | `ho_ten`, `so_dien_thoai`, `dia_chi`, `ngay_dang_ky` | `ho_ten` không rỗng, `so_dien_thoai UNIQUE` (cho phép `NULL`, cấm chuỗi rỗng `''`) |
| `hoa_don` | `ma_hoa_don` | `ma_khach`, `ngay_lap`, `tong_tien`, `trang_thai`, `ghi_chu` | `tong_tien >= 0`, `trang_thai IN ('da_lap', 'da_huy')`, mặc định `'da_lap'` |
| `chi_tiet_hoa_don` | `(ma_hoa_don, ma_hang)` | `so_luong`, `don_gia_ban` | `so_luong > 0`, `don_gia_ban > 0` |
| `phieu_nhap_kho` | `ma_phieu_nhap` | `ma_hang`, `so_luong`, `don_gia_nhap`, `ngay_nhap`, `ghi_chu` | `so_luong > 0`, `don_gia_nhap IS NULL OR > 0`; các cột phụ đều có mặc định/nullable |

### Điểm cần thống nhất với từng bạn
- **Với Lũy (`sp_nhap_kho`, `trg_kiem_soat_hang_hoa`):**
  - `phieu_nhap_kho` chỉ bắt buộc truyền `(ma_hang, so_luong)`; các cột `don_gia_nhap`, `ngay_nhap`, `ghi_chu` có thể bỏ qua.
  - Khi `trg_tru_kho` trừ kho bằng `UPDATE hang_hoa SET ton_kho = ton_kho - NEW.so_luong ...`, trigger `trg_kiem_soat_hang_hoa` (`BEFORE INSERT OR UPDATE` trên `hang_hoa`) sẽ được kích hoạt theo sau — cần đảm bảo `trg_kiem_soat_hang_hoa` cho phép cập nhật `ton_kho` khi `ma_hang` không đổi và `ton_kho >= 0`, và dùng `IF TG_OP = 'UPDATE'` trước khi đọc `OLD`.
- **Với Phúc (`sp_lap_hoa_don`, 3 kịch bản A/B/C):**
  - Trong `02_data.sql`, 3 mặt hàng `ma_hang = 1, 2, 3` đã được thiết lập sẵn **`ton_kho = 100`** đúng theo kịch bản mẫu ở mục 9 của README.
  - `sp_lap_hoa_don` chỉ chèn vào `chi_tiet_hoa_don (ma_hoa_don, ma_hang, so_luong, don_gia_ban)`, **không tự trừ `hang_hoa.ton_kho`** vì `trg_tru_kho` đã đảm nhiệm việc đó. Không viết `COMMIT`/`ROLLBACK` bên trong `sp_lap_hoa_don`.
- **Với Sang (`sp_huy_hoa_don`, `trg_kiem_soat_chi_tiet`):**
  - Trạng thái hóa đơn chỉ nhận `'da_lap'` hoặc `'da_huy'`. Dữ liệu mẫu có sẵn hóa đơn `201..220` ở trạng thái `'da_huy'` để Sang kiểm thử ngay.
  - Tất cả khóa ngoại đều để `ON UPDATE RESTRICT ON DELETE RESTRICT`, nên hóa đơn đã có chi tiết không thể xóa cứng trực tiếp, chỉ chuyển trạng thái `'da_huy'` và hoàn kho.
- **Với Linh (`fn_doanh_thu`, Q1–Q3, `mv_doanh_thu_ngay`):**
  - Dùng cột `hoa_don.ngay_lap` (`TIMESTAMP`), `hoa_don.tong_tien`, lọc `hoa_don.trang_thai = 'da_lap'`.
  - Dữ liệu mẫu có 3 mặt hàng `38, 39, 40` chưa phát sinh bán hàng và 5 khách hàng `56..60` chưa có hóa đơn để Q3 (`EXCEPT` / `UNION` / `INTERSECT`) có kết quả phong phú.
- **Với Huyền (`fn_tra_cuu_hang_hoa`, `fn_thanh_tien`, Q4–Q6, `v_hoa_don_chi_tiet`):**
  - Trong `chi_tiet_hoa_don`, cột đơn giá lúc bán tên là `don_gia_ban` (khác với `hang_hoa.don_gia`) nên khi `JOIN` hai bảng không bị trùng tên cột.
  - `hoa_don.ngay_lap` được sinh lùi dần từ thời điểm hiện tại `LOCALTIMESTAMP` về khoảng 82 ngày trước, luôn đảm bảo có nhiều hóa đơn trong 30 ngày gần nhất cho Q5.
  - Các mặt hàng `34, 35, 36, 37` có tồn kho thấp (`5, 8, 10, 12`) dưới mức trung bình để Q4 trả về kết quả rõ ràng.
- **Với Quân (`sp_them_khach_hang`, `trg_chan_xoa_khach_hang`, `07_tests.sql`, backup/restore):**
  - Trong `khach_hang`, nếu khách không nhập SĐT (mặc định `''`), `sp_them_khach_hang` nên chuẩn hóa `NULLIF(btrim(p_sdt), '')` để không bị lỗi trùng chuỗi rỗng với ràng buộc `uq_khach_hang_sdt`.
  - Khách hàng `56..60` chưa có hóa đơn để thử ca xóa khách hàng hợp lệ; khách `1..55` đã có hóa đơn để thử ca chặn xóa.
  - Nhắc cả nhóm kiểm tra lại yêu cầu mục "Gói nộp bài" trong PDF (PDF ghi thư mục `src/`, còn README ghi `database/` — cần hỏi thầy hoặc đồng bộ tên thư mục trước khi nén `NhomXX_DT01.zip`).

---

## 3. Quy trình đẩy code lên GitHub cho Trâm

```bash
git clone <URL_REPOSITORY_NHOM>
cd DT01_Ban_hang_sieu_thi_mini
git switch -c feature/tram-schema-data

git add database/01_schema.sql database/02_data.sql database/05_functions.sql database/06_triggers.sql database/07_tests.sql erd/database_erd.png
git commit -m "Tram: Hoan thanh schema, du lieu mau, ERD, fn_ton_kho va trg_tru_kho"
git push -u origin feature/tram-schema-data
```
Sau đó mở Pull Request vào nhánh chung (`develop` hoặc `main`) và thông báo các thành viên kéo code về dùng.
