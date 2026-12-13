# DT01 – Xây dựng cơ sở dữ liệu bán hàng siêu thị mini
**Học phần:** Hệ quản trị cơ sở dữ liệu (31241283)  
**Hệ quản trị CSDL:** PostgreSQL 18  
**Công cụ:** pgAdmin 4 hoặc `psql`  
**Ngôn ngữ:** SQL và PL/pgSQL  
**Thành viên:** Lũy, Phúc, Trâm, Sang, Linh, Huyền, Quân (7 thành viên)

---

## 1. Mục tiêu dự án

Xây dựng cơ sở dữ liệu quản lý hoạt động bán hàng của siêu thị mini, bao gồm hàng hóa, danh mục, khách hàng, hóa đơn, chi tiết hóa đơn, nhập kho và tồn kho.

Câu hỏi trọng tâm của đề tài:

> Làm thế nào để lập một hóa đơn gồm nhiều mặt hàng mà nếu chỉ một mặt hàng không đủ tồn kho thì toàn bộ hóa đơn bị hủy, không để lại hóa đơn dở dang và không trừ kho các mặt hàng trước đó?

Giải pháp được triển khai bằng thủ tục lập hóa đơn kết hợp với trigger trừ kho và cơ chế giao dịch/rollback của PostgreSQL.

### 1.1. Các yêu cầu kỹ thuật chung

Cả nhóm cần hoàn thành các yêu cầu sau:

- Tối thiểu 6 bảng có khóa chính và khóa ngoại phù hợp.
- Tối thiểu 6 truy vấn, có các dạng: JOIN, truy vấn lồng, GROUP BY/HAVING, phép toán tập hợp và CTE.
- Tối thiểu 2 khung nhìn, trong đó có 1 materialized view.
- Tối thiểu 3 thủ tục.
- Tối thiểu 3 hàm (không tính hàm trigger).
- Tối thiểu 3 trigger, bao phủ INSERT, UPDATE, DELETE và BEFORE, AFTER.
- Mỗi đối tượng SQL có ít nhất 2 ca kiểm thử: hợp lệ và không hợp lệ.
- Có tệp sao lưu PostgreSQL định dạng custom bằng `pg_dump -Fc` và kiểm tra phục hồi bằng `pg_restore`.
- Có báo cáo, ERD, mã nguồn SQL, dữ liệu mẫu, kết quả kiểm thử và slide theo yêu cầu nộp bài.

---

## 2. Bảng phân công thành viên

| Thành viên | Phần SQL phụ trách | Công việc kỹ thuật đi kèm | Phần báo cáo phụ trách |
|---|---|---|---|
| **Lũy** | `sp_nhap_kho`, `trg_kiem_soat_hang_hoa` | Quy tắc nghiệp vụ R1–R9; kiểm thử nhập kho và kiểm soát hàng hóa | Bìa, mục 1, mục 2, mục 4.2a, mục 4.4a |
| **Phúc** | `sp_lap_hoa_don` | Thực hiện 3 kịch bản A/B/C; lập bảng tồn kho trước và sau từng kịch bản | Mục 4.2b, mục 5 |
| **Trâm** | `trg_tru_kho`, `fn_ton_kho` | Thiết kế schema, ERD, dữ liệu mẫu; phụ trách `01_schema.sql`, `02_data.sql` | Mục 3, mục 4.3c, mục 4.4b |
| **Sang** | `sp_huy_hoa_don`, `trg_kiem_soat_chi_tiet` | Kiểm thử hủy hóa đơn, hủy trùng và kiểm soát sửa/xóa chi tiết; tổng hợp tài liệu tham khảo | Mục 4.2c, mục 4.4c, mục 7 |
| **Linh** | `fn_doanh_thu` | Truy vấn Q1–Q3, `mv_doanh_thu_ngay`; định dạng báo cáo và gom phụ lục mã nguồn | Mục 4.1a, mục 4.3a |
| **Huyền** | `fn_tra_cuu_hang_hoa`, `fn_thanh_tien` | Truy vấn Q4–Q6, view `v_hoa_don_chi_tiet`; giải thích IMMUTABLE/STABLE/VOLATILE | Mục 4.1b, mục 4.3b, mục 6 |
| **Quân** | `sp_them_khach_hang`, `trg_chan_xoa_khach_hang` | Ghép `07_tests.sql`, tích hợp các file SQL, chạy kiểm thử tổng, sao lưu/phục hồi và chuẩn bị gói nộp | Mục 4.2d, mục 4.4d, phụ lục kiểm thử |

**Lưu ý:** Bảng trên phân công phần việc và phần báo cáo, không giao nhiệm vụ điều phối nhóm. Mỗi thành viên chịu trách nhiệm hoàn thành, kiểm thử và gửi phần việc của mình; các phần có liên quan cần trao đổi trực tiếp để thống nhất cấu trúc và cách gọi.

---

## 3. Cấu trúc repository GitHub đề xuất

Repository dùng để lưu mã nguồn SQL, tài liệu thiết kế và sản phẩm cuối cùng. Có thể tổ chức như sau:

```text
DT01_Ban_hang_sieu_thi_mini/
│
├── README.md                          Quân (chuẩn bị gói nộp, hướng dẫn chạy)
│
├── database/
│   ├── 01_schema.sql                  Trâm
│   ├── 02_data.sql                    Trâm
│   ├── 03_queries_views.sql           Linh (Q1–Q3, mv_doanh_thu_ngay)
│   │                                  Huyền (Q4–Q6, v_hoa_don_chi_tiet)
│   ├── 04_procedures.sql              Lũy (sp_nhap_kho)
│   │                                  Phúc (sp_lap_hoa_don)
│   │                                  Sang (sp_huy_hoa_don)
│   │                                  Quân (sp_them_khach_hang)
│   ├── 05_functions.sql               Linh (fn_doanh_thu)
│   │                                  Huyền (fn_tra_cuu_hang_hoa, fn_thanh_tien)
│   │                                  Trâm (fn_ton_kho)
│   ├── 06_triggers.sql                Lũy (trg_kiem_soat_hang_hoa)
│   │                                  Trâm (trg_tru_kho)
│   │                                  Sang (trg_kiem_soat_chi_tiet)
│   │                                  Quân (trg_chan_xoa_khach_hang)
│   └── 07_tests.sql                   Mỗi người viết test phần mình, Quân ghép
│
├── erd/
│   └── database_erd.png               Trâm
│
├── report/
│   └── Bao_cao_DT01.pdf               Linh ghép và định dạng
│                                      (Lũy: bìa, mục 1–2, 4.2a, 4.4a
│                                       Trâm: mục 3, 4.3c, 4.4b
│                                       Linh: mục 4.1a, 4.3a
│                                       Huyền: mục 4.1b, 4.3b, mục 6
│                                       Phúc: mục 4.2b, mục 5
│                                       Sang: mục 4.2c, 4.4c, mục 7
│                                       Quân: mục 4.2d, 4.4d, phụ lục kiểm thử)
│
├── backup/
│   └── database.backup                Quân (pg_dump -Fc và kiểm tra pg_restore)
│
└── presentation/
    └── Slide_DT01.pdf                 README không ghi rõ người phụ trách,
                                       cần nhóm thống nhất
```

Tên file và thư mục có thể điều chỉnh theo thống nhất của nhóm, nhưng phải bảo đảm dễ hiểu và giữ thứ tự chạy SQL.

### 3.1. Ý nghĩa các file SQL

| File | Nội dung | Người/phần phụ trách |
|---|---|---|
| `01_schema.sql` | Tạo bảng, khóa chính, khóa ngoại, CHECK, UNIQUE, chỉ mục | Trâm |
| `02_data.sql` | Dữ liệu mẫu cho danh mục, hàng hóa, khách hàng, hóa đơn, chi tiết hóa đơn, phiếu nhập | Trâm |
| `03_queries_views.sql` | Q1–Q6, view thường và materialized view | Linh, Huyền |
| `04_procedures.sql` | Các thủ tục nhập kho, lập hóa đơn, hủy hóa đơn, thêm khách hàng | Lũy, Phúc, Sang, Quân |
| `05_functions.sql` | Các hàm doanh thu, tra cứu hàng hóa, thành tiền, tồn kho | Linh, Huyền, Trâm |
| `06_triggers.sql` | Các trigger kiểm soát hàng hóa, trừ kho, kiểm soát chi tiết, chặn xóa khách | Lũy, Trâm, Sang, Quân |
| `07_tests.sql` | Tập hợp ca kiểm thử của tất cả thành viên | Mỗi người viết test phần mình; Quân ghép |

Không tự ý đổi tên bảng, tên cột hoặc kiểu dữ liệu sau khi Trâm đã chốt schema. Nếu phát hiện cần thay đổi, trao đổi với các thành viên đang sử dụng đối tượng đó trước khi cập nhật.

---

## 4. Quy trình làm việc trên GitHub

### 4.1. Cách chuẩn bị môi trường

Mỗi thành viên cần:

1. Cài PostgreSQL 18.
2. Cài pgAdmin 4 hoặc sử dụng `psql`.
3. Được cấp quyền truy cập repository GitHub của nhóm.
4. Clone repository về máy.
5. Tạo một database riêng để phát triển và kiểm thử, tránh thao tác trực tiếp trên dữ liệu dùng chung.
6. Đọc README và schema mới nhất trước khi viết SQL phụ thuộc vào bảng của người khác.

### 4.2. Quy tắc Git đề xuất

Để hạn chế ghi đè công việc của nhau, mỗi người làm trên branch riêng:

| Thành viên | Branch gợi ý |
|---|---|
| Lũy | `feature/luy-nhap-kho` |
| Phúc | `feature/phuc-lap-hoa-don` |
| Trâm | `feature/tram-schema-data` |
| Sang | `feature/sang-huy-hoa-don` |
| Linh | `feature/linh-doanh-thu` |
| Huyền | `feature/huyen-truy-van-ham` |
| Quân | `feature/quan-tests-integration` |

Các lệnh cơ bản:

```bash
# Clone repository lần đầu
git clone <URL_REPOSITORY>
cd DT01_Ban_hang_sieu_thi_mini

# Xem branch hiện tại
git branch

# Tạo và chuyển sang branch của mình
git switch -c feature/ten-cong-viec

# Kiểm tra file thay đổi
git status

# Đưa file cần gửi lên Git
git add database/ten_file.sql
git commit -m "Mo ta noi dung thay doi"

# Đẩy branch lên GitHub
git push -u origin feature/ten-cong-viec
```

Sau khi hoàn thành, tạo Pull Request từ branch cá nhân vào branch chung mà nhóm thống nhất (ví dụ `develop`). Kiểm tra nội dung thay đổi trước khi merge. Không commit file cấu hình cá nhân có mật khẩu, thông tin kết nối riêng hoặc dữ liệu nhạy cảm.

### 4.3. Quy tắc viết và gửi SQL

- Mỗi đối tượng SQL cần có chú thích tác giả ngay phía trên lệnh tạo:

```sql
-- Tac gia: Ho va ten
```

- Tên bảng, cột, hàm và thủ tục dùng chữ thường, `snake_case`, không dấu.
- Thủ tục đặt tiền tố `sp_`; hàm đặt tiền tố `fn_`; trigger đặt tiền tố `trg_`; hàm trigger có thể đặt `trg_fn_`.
- Dùng `CREATE OR REPLACE` khi phù hợp hoặc xử lý đối tượng cũ để file có thể chạy lại.
- Không tự ý sửa file SQL do thành viên khác phụ trách.
- Khi phát hiện lỗi ở phần liên quan, gửi người phụ trách tên file, câu lệnh gây lỗi và thông báo lỗi cụ thể.
- Mỗi người phải gửi kèm lệnh kiểm thử và kết quả thực tế, không chỉ gửi phần code tạo đối tượng.

---

## 5. Hướng dẫn công việc chi tiết từng thành viên

## 5.1. Lũy – Nhập kho và kiểm soát hàng hóa

**Phần phụ trách**
- Thủ tục `sp_nhap_kho`.
- Trigger `trg_kiem_soat_hang_hoa`.
- Quy tắc nghiệp vụ R1–R9.
- Báo cáo: bìa, mục 1, mục 2, mục 4.2a và mục 4.4a.

**Cần nhận/thống nhất với ai?**
- Nhận tên bảng, tên cột và kiểu dữ liệu chính thức từ Trâm, đặc biệt là `hang_hoa`, `phieu_nhap_kho`.
- Thống nhất với Trâm về cột tồn kho và cách cập nhật tồn để trigger kiểm soát hàng hóa không xung đột với trigger trừ kho.
- Thống nhất với Quân vị trí đưa thủ tục và trigger vào các file SQL tổng.

**Cách thực hiện**
1. Viết danh sách quy tắc nghiệp vụ R1–R9, mô tả rõ điều kiện hợp lệ và hành vi khi vi phạm.
2. Viết `sp_nhap_kho`: nhận mã hàng và số lượng nhập; kiểm tra số lượng phải lớn hơn 0; kiểm tra mã hàng tồn tại; ghi phiếu nhập; cộng số lượng vào tồn kho; trả lại tồn kho mới bằng tham số INOUT.
3. Viết `trg_kiem_soat_hang_hoa`: gắn vào bảng `hang_hoa`, chạy BEFORE INSERT OR UPDATE, kiểm tra tên hàng không rỗng, đơn giá > 0, tồn kho ≥ 0; không cho đổi mã hàng khi UPDATE.
4. Khi dùng `OLD`, phải phân biệt thao tác UPDATE bằng `TG_OP`, vì INSERT không có bản ghi `OLD`.
5. Viết ca kiểm thử thành công và ca vi phạm.
6. Gửi SQL, kết quả kiểm thử và nội dung báo cáo tương ứng lên branch cá nhân.

**Kiểm thử cần có**
- Nhập kho hợp lệ: tồn tăng đúng và có phiếu nhập.
- Nhập số lượng bằng 0 hoặc âm: báo lỗi.
- Thêm/sửa hàng hợp lệ: thành công.
- Đơn giá không hợp lệ hoặc tồn kho âm: bị chặn.

---

## 5.2. Phúc – Lập hóa đơn và kịch bản trọng tâm

**Phần phụ trách**
- Thủ tục `sp_lap_hoa_don`.
- Ba kịch bản A/B/C và bảng tồn kho trước/sau.
- Báo cáo: mục 4.2b và mục 5.

**Cần nhận/thống nhất với ai?**
- Nhận schema và dữ liệu mẫu từ Trâm: `khach_hang`, `hang_hoa`, `hoa_don`, `chi_tiet_hoa_don`.
- Thống nhất với Trâm về trigger `trg_tru_kho`: thủ tục chỉ chèn chi tiết, trigger chịu trách nhiệm trừ kho.
- Thống nhất với Quân cách chạy các kịch bản trong file kiểm thử tổng.

**Cách thực hiện**
1. Viết `sp_lap_hoa_don`, nhận mã khách và danh sách mặt hàng dạng JSONB; mỗi phần tử gồm mã hàng và số lượng.
2. Kiểm tra khách hàng tồn tại, danh sách JSONB là mảng và không rỗng.
3. Tạo hóa đơn và lấy mã hóa đơn vừa tạo.
4. Duyệt từng mặt hàng: khóa dòng hàng bằng `SELECT ... FOR UPDATE`; kiểm tra hàng tồn tại, số lượng > 0 và tồn kho đủ.
5. Chèn từng dòng vào `chi_tiet_hoa_don`; trigger của Trâm sẽ trừ kho.
6. Sau khi xử lý danh sách, tính lại tổng tiền hóa đơn từ các dòng chi tiết.
7. Không tự trừ kho lần nữa trong thủ tục. Không viết `COMMIT` hoặc `ROLLBACK` thủ công trong thủ tục lập hóa đơn.
8. Nếu có mặt hàng thiếu tồn, để lỗi phát sinh làm toàn bộ lệnh gọi thất bại và PostgreSQL rollback các thay đổi trong lệnh đó.
9. Chạy ba kịch bản và lưu lại số tồn, số hóa đơn, trạng thái hóa đơn trước/sau.

**Ba kịch bản bắt buộc**
- **A – Đủ hàng:** lập hóa đơn có nhiều mặt hàng và tồn kho giảm đúng.
- **B – Thiếu một mặt hàng:** đặt mặt hàng thiếu ở cuối danh sách; chứng minh các mặt hàng đứng trước cũng không bị trừ kho và không có hóa đơn mới được giữ lại.
- **C – Hủy hóa đơn:** hủy hóa đơn đã lập ở A; tồn kho được hoàn lại đúng.

**Kiểm thử bổ sung**
- Khách hàng không tồn tại.
- Danh sách mặt hàng rỗng.
- Số lượng bằng 0 hoặc âm.
- Mã hàng không tồn tại.

---

## 5.3. Trâm – Thiết kế CSDL, dữ liệu, trigger trừ kho

**Phần phụ trách**
- `01_schema.sql`, `02_data.sql`.
- Trigger `trg_tru_kho`.
- Hàm `fn_ton_kho`.
- ERD.
- Báo cáo: mục 3, mục 4.3c và mục 4.4b.

**Cần gửi cho ai/cần nhận gì?**
- Gửi schema đã chốt cho cả nhóm để mọi người viết đúng tên bảng và cột.
- Thống nhất với Lũy về cập nhật tồn kho và trigger kiểm soát hàng hóa.
- Thống nhất với Phúc về cấu trúc chi tiết hóa đơn và trigger trừ kho.
- Thống nhất với Sang về khóa ngoại hóa đơn – khách hàng và chi tiết hóa đơn – hàng hóa.
- Thống nhất với Linh và Huyền về dữ liệu cần có để truy vấn cho ra kết quả có ý nghĩa.

**Cách thực hiện**
1. Thiết kế tối thiểu 6 bảng: `danh_muc`, `hang_hoa`, `khach_hang`, `hoa_don`, `chi_tiet_hoa_don`, `phieu_nhap_kho`.
2. Khai báo khóa chính, khóa ngoại, CHECK và UNIQUE phù hợp.
3. Quy định các ràng buộc chính: đơn giá > 0; tồn kho ≥ 0; số lượng > 0; trạng thái hóa đơn chỉ nhận `da_lap` hoặc `da_huy`; tổng tiền ≥ 0.
4. Chi tiết hóa đơn dùng khóa chính kép gồm mã hóa đơn và mã hàng.
5. Tạo chỉ mục phù hợp, ví dụ theo ngày hóa đơn và mã hàng trong chi tiết.
6. Vẽ ERD và xuất ảnh vào thư mục `erd/`.
7. Viết dữ liệu mẫu bằng `generate_series`: danh mục tối thiểu 20 dòng, khách hàng tối thiểu 50 dòng, hóa đơn tối thiểu 200 dòng, hàng hóa vài chục dòng và chi tiết hóa đơn tương ứng.
8. Bảo đảm tồn kho sau khi nạp dữ liệu khớp với các chi tiết hóa đơn mẫu. Nạp dữ liệu trước khi tạo trigger để trigger không tự trừ kho thêm lần nữa.
9. Viết `trg_tru_kho`: gắn vào `chi_tiet_hoa_don`, chạy AFTER INSERT; cập nhật tồn kho nếu còn đủ; nếu không cập nhật được hàng tương ứng thì báo lỗi.
10. Viết `fn_ton_kho`: nhận mã hàng và trả tồn kho hiện tại; trả NULL nếu mã hàng không tồn tại; khai báo STABLE.
11. Chạy thử schema và data trên database trống trước khi gửi cho cả nhóm.

**Kiểm thử cần có**
- Thêm chi tiết hợp lệ: tồn kho giảm đúng.
- Thêm chi tiết vượt tồn: bị chặn.
- `fn_ton_kho` trả đúng tồn hiện tại.
- Tra cứu mã hàng không tồn tại: trả NULL.

**Sản phẩm cần bàn giao**
- `01_schema.sql`.
- `02_data.sql`.
- `database_erd.png`.
- `trg_tru_kho`, `fn_ton_kho` và các lệnh kiểm thử.

---

## 5.4. Sang – Hủy hóa đơn và kiểm soát chi tiết hóa đơn

**Phần phụ trách**
- Thủ tục `sp_huy_hoa_don`.
- Trigger `trg_kiem_soat_chi_tiet`.
- Kiểm thử hủy hóa đơn.
- Tổng hợp tài liệu tham khảo.
- Báo cáo: mục 4.2c, mục 4.4c và mục 7.

**Cần nhận/thống nhất với ai?**
- Nhận schema từ Trâm, đặc biệt trạng thái hóa đơn và quan hệ giữa hóa đơn với chi tiết hóa đơn.
- Thống nhất với Phúc về quy trình lập hóa đơn và trạng thái ban đầu.
- Thống nhất với Quân về cách đưa các ca kiểm thử hủy vào `07_tests.sql`.

**Cách thực hiện**
1. Viết `sp_huy_hoa_don`, nhận mã hóa đơn và trả thông báo kết quả qua tham số INOUT.
2. Kiểm tra hóa đơn tồn tại và khóa dòng hóa đơn khi xử lý.
3. Nếu hóa đơn đã `da_huy`, báo lỗi hủy trùng.
4. Hoàn kho bằng cách cộng lại số lượng trong các dòng chi tiết của hóa đơn vào hàng hóa.
5. Cập nhật trạng thái hóa đơn thành `da_huy`.
6. Không sửa hoặc xóa các dòng chi tiết khi hủy hóa đơn.
7. Viết `trg_kiem_soat_chi_tiet`: BEFORE UPDATE OR DELETE trên `chi_tiet_hoa_don`; nếu hóa đơn đã hủy thì chặn thao tác.
8. Khi DELETE trả về `OLD`; khi UPDATE trả về `NEW`.
9. Tổng hợp tài liệu tham khảo, ghi rõ tài liệu PostgreSQL 18 đã sử dụng.

**Kiểm thử cần có**
- Hủy hóa đơn thành công: tồn kho được hoàn đúng.
- Hủy hóa đơn không tồn tại: báo lỗi.
- Hủy hóa đơn đã hủy: báo lỗi hủy trùng.
- Sửa hoặc xóa chi tiết của hóa đơn đã hủy: bị chặn.

**Lưu ý báo cáo:** sửa hoặc xóa chi tiết của hóa đơn còn hiệu lực hiện chưa tự điều chỉnh tồn kho; ghi nhận đây là hạn chế và hướng mở rộng.

---

## 5.5. Linh – Doanh thu, truy vấn Q1–Q3 và materialized view

**Phần phụ trách**
- Hàm `fn_doanh_thu`.
- Truy vấn Q1–Q3.
- Materialized view `mv_doanh_thu_ngay`.
- Định dạng báo cáo và phụ lục mã nguồn.
- Báo cáo: mục 4.1a và mục 4.3a.

**Cần nhận/thống nhất với ai?**
- Nhận schema và dữ liệu từ Trâm.
- Thống nhất với Trâm về tên cột ngày lập hóa đơn, tổng tiền và trạng thái hóa đơn.
- Thống nhất với Huyền để tránh trùng nội dung truy vấn và view.
- Nhận nội dung báo cáo của các thành viên để định dạng và ghép phụ lục.

**Cách thực hiện**
1. Viết `fn_doanh_thu`, nhận ngày bắt đầu và ngày kết thúc, trả về tổng doanh thu.
2. Kiểm tra ngày đầu vào hợp lệ; nếu ngày bắt đầu lớn hơn ngày kết thúc thì báo lỗi.
3. Chỉ tính hóa đơn có trạng thái `da_lap`; không tính hóa đơn đã hủy.
4. Tính trọn ngày kết thúc và trả 0 nếu không có hóa đơn trong khoảng.
5. Viết Q1 là truy vấn JOIN nhiều bảng, ví dụ chi tiết hóa đơn kèm tên khách và tên hàng.
6. Viết Q2 là doanh thu theo danh mục, sử dụng GROUP BY và HAVING.
7. Viết Q3 sử dụng phép toán tập hợp UNION, INTERSECT hoặc EXCEPT.
8. Tạo `mv_doanh_thu_ngay`, tổng hợp số hóa đơn và doanh thu theo ngày của hóa đơn đã lập.
9. Tạo chỉ mục duy nhất theo ngày nếu cần dùng `REFRESH MATERIALIZED VIEW CONCURRENTLY`.
10. Định dạng báo cáo A4, Times New Roman 13, độ dài 20–35 trang chưa kể phụ lục; gom mã nguồn vào phụ lục.

**Kiểm thử cần có**
- Khoảng ngày hợp lệ, đối chiếu kết quả với truy vấn tính trực tiếp.
- Ngày bắt đầu lớn hơn ngày kết thúc: báo lỗi.
- Khoảng ngày không có hóa đơn: trả 0.

---

## 5.6. Huyền – Tra cứu hàng hóa, Q4–Q6, view và kết luận

**Phần phụ trách**
- Hàm `fn_tra_cuu_hang_hoa`.
- Hàm `fn_thanh_tien`.
- Truy vấn Q4–Q6.
- View thường `v_hoa_don_chi_tiet`.
- Giải thích IMMUTABLE/STABLE/VOLATILE.
- Báo cáo: mục 4.1b, mục 4.3b và mục 6.

**Cần nhận/thống nhất với ai?**
- Nhận schema và dữ liệu mẫu từ Trâm, đặc biệt bảng hàng hóa, danh mục, hóa đơn, chi tiết hóa đơn và khách hàng.
- Thống nhất với Linh về phạm vi Q1–Q3 và Q4–Q6 để không trùng truy vấn.
- Thống nhất với Quân về thứ tự chạy file, vì view có thể phụ thuộc vào bảng và hàm đã được tạo.
- Đọc kết quả thực hiện của các thành viên trước khi viết kết luận chung.

**Cách thực hiện**
1. Viết `fn_tra_cuu_hang_hoa`: nhận từ khóa mặc định chuỗi rỗng; trả về bảng gồm mã hàng, tên hàng, tên danh mục, đơn giá và tồn kho.
2. Tìm kiếm không phân biệt chữ hoa/chữ thường theo tên hàng; sắp xếp theo mã hàng; khai báo STABLE.
3. Viết `fn_thanh_tien`: nhận số lượng và đơn giá, trả tích của hai giá trị; khai báo IMMUTABLE vì kết quả chỉ phụ thuộc tham số, không đọc dữ liệu bảng.
4. Viết Q4: tìm hàng có tồn kho thấp hơn mức trung bình bằng truy vấn lồng.
5. Viết Q5: tìm top 5 hàng bán chạy trong 30 ngày gần nhất bằng CTE.
6. Viết Q6: tìm khách hàng có tổng chi tiêu cao hơn mức trung bình bằng CTE hoặc truy vấn lồng kết hợp JOIN.
7. Tạo view `v_hoa_don_chi_tiet`, JOIN hóa đơn, khách hàng, chi tiết hóa đơn và hàng hóa; tính thành tiền trực tiếp bằng phép nhân trong view.
8. Giải thích:
   - `IMMUTABLE`: kết quả chỉ phụ thuộc tham số, không phụ thuộc dữ liệu CSDL.
   - `STABLE`: có thể đọc dữ liệu CSDL nhưng không thay đổi dữ liệu trong quá trình gọi; ổn định trong một câu lệnh.
   - `VOLATILE`: mặc định, có thể thay đổi dữ liệu hoặc cho kết quả khác giữa các lần gọi.
9. Viết mục 6 sau khi đọc kết quả và hạn chế của các phần khác: kết luận, hạn chế và hướng mở rộng.

**Kiểm thử cần có**
- Tra cứu từ khóa có kết quả.
- Tra cứu từ khóa không khớp: trả 0 dòng.
- `fn_thanh_tien` với dữ liệu hợp lệ.
- Kiểm tra số lượng bằng 0 hoặc NULL theo quy tắc đã thống nhất.

---

## 5.7. Quân – Thêm khách hàng, kiểm thử tổng và tích hợp

**Phần phụ trách**
- Thủ tục `sp_them_khach_hang`.
- Trigger `trg_chan_xoa_khach_hang`.
- Ghép `07_tests.sql`.
- Tích hợp các file SQL, chạy thử toàn bộ, sao lưu/phục hồi.
- Báo cáo: mục 4.2d, mục 4.4d và phụ lục kiểm thử.

**Cần nhận/thống nhất với ai?**
- Nhận file SQL đã hoàn thành và test riêng từ từng thành viên.
- Nhận schema chính thức từ Trâm.
- Thống nhất với Sang về ràng buộc khóa ngoại và điều kiện xóa khách hàng đã có hóa đơn.
- Thống nhất với tất cả thành viên về phiên bản cuối của từng file trước khi tích hợp.

**Cách thực hiện**
1. Viết `sp_them_khach_hang`: nhận họ tên, số điện thoại (mặc định rỗng), trả mã khách hàng qua tham số INOUT.
2. Kiểm tra họ tên không rỗng và số điện thoại không trùng.
3. Viết `trg_chan_xoa_khach_hang`: BEFORE DELETE trên `khach_hang`; nếu khách đã có hóa đơn thì báo lỗi; nếu chưa có thì cho phép xóa.
4. Tập hợp ca kiểm thử của từng thành viên vào `07_tests.sql`.
5. Kiểm tra thứ tự chạy file từ `01_schema.sql` đến `07_tests.sql`; chạy trên database trống để phát hiện phụ thuộc bị thiếu.
6. Với ca kiểm thử cố ý gây lỗi, dùng khối xử lý ngoại lệ phù hợp để script tiếp tục chạy và in ra thông báo.
7. Ghi lại lỗi, file phát sinh lỗi và gửi đúng thành viên phụ trách sửa.
8. Tạo bản sao lưu bằng `pg_dump -Fc`.
9. Tạo database trống khác và phục hồi bằng `pg_restore`; kiểm tra số dòng, thủ tục, hàm và trigger sau phục hồi.
10. Tổng hợp log kiểm thử để đưa vào phụ lục báo cáo.

**Kiểm thử cần có**
- Thêm khách hàng hợp lệ.
- Xóa khách vừa tạo nhưng chưa có hóa đơn: thành công.
- Họ tên rỗng hoặc số điện thoại trùng: bị chặn.
- Xóa khách đã có hóa đơn: bị chặn.

---

## 6. Quy tắc nghiệp vụ R1–R9

| Mã | Quy tắc | Phần hiện thực |
|---|---|---|
| R1 | Đơn giá > 0, tên hàng không rỗng | CHECK và `trg_kiem_soat_hang_hoa` |
| R2 | Tồn kho không bao giờ âm | CHECK, `trg_kiem_soat_hang_hoa`, `trg_tru_kho` |
| R3 | Số lượng nhập kho > 0 | `sp_nhap_kho` và CHECK |
| R4 | Hóa đơn phải có ít nhất 1 mặt hàng, khách hàng phải tồn tại | `sp_lap_hoa_don` |
| R5 | Thiếu tồn ở bất kỳ mặt hàng nào thì cả hóa đơn bị hủy (rollback) | `sp_lap_hoa_don` và `trg_tru_kho` |
| R6 | Chỉ trigger `trg_tru_kho` mới trừ kho khi bán | `trg_tru_kho` |
| R7 | Chỉ hủy hóa đơn `da_lap`; hủy xong hoàn kho; không hủy hai lần | `sp_huy_hoa_don` |
| R8 | Không sửa/xóa chi tiết của hóa đơn đã hủy | `trg_kiem_soat_chi_tiet` |
| R9 | Không xóa khách hàng đã có hóa đơn | `trg_chan_xoa_khach_hang` |

### 6.1. Quy ước tránh trừ kho hai lần

- `sp_lap_hoa_don` chỉ kiểm tra và chèn chi tiết hóa đơn.
- `trg_tru_kho` là nơi thực hiện trừ kho khi thêm chi tiết.
- `sp_huy_hoa_don` hoàn kho và đổi trạng thái hóa đơn.
- Trigger kiểm soát chi tiết ngăn sửa/xóa chi tiết của hóa đơn đã hủy.
- Không tự viết COMMIT/ROLLBACK trong thủ tục lập hóa đơn; để cơ chế giao dịch của PostgreSQL xử lý khi có lỗi.

---

## 7. Thứ tự phụ thuộc và bàn giao giữa các thành viên

| Thứ tự | Người/phần việc | Sản phẩm cần bàn giao | Người cần sử dụng |
|---|---|---|---|
| 1 | Trâm | Schema, tên bảng/cột, ERD, dữ liệu mẫu | Tất cả thành viên |
| 2 | Lũy | Quy tắc R1–R9, thủ tục nhập kho, trigger kiểm soát hàng | Cả nhóm; đặc biệt Trâm |
| 3 | Trâm | Trigger trừ kho, hàm tồn kho | Phúc, Sang và Quân |
| 4 | Phúc | Thủ tục lập hóa đơn, 3 kịch bản A/B/C | Sang, Quân và người viết báo cáo |
| 5 | Sang | Thủ tục hủy hóa đơn, trigger kiểm soát chi tiết | Quân và nhóm báo cáo |
| 6 | Linh, Huyền | Truy vấn, hàm và view | Quân để tích hợp; Linh để ghép báo cáo |
| 7 | Quân | Bộ kiểm thử tổng, kết quả tích hợp, backup/restore | Cả nhóm |
| 8 | Tất cả | Nội dung báo cáo phần được giao | Linh ghép và định dạng báo cáo |

### 7.1. Những điểm bắt buộc phải thống nhất

- **Trâm ↔ tất cả:** tên bảng, tên cột, kiểu dữ liệu, khóa chính/khóa ngoại.
- **Lũy ↔ Trâm:** cập nhật tồn kho và các trigger cùng tác động lên bảng `hang_hoa`.
- **Phúc ↔ Trâm:** thủ tục lập hóa đơn chèn chi tiết; trigger trừ kho thực hiện giảm tồn.
- **Phúc ↔ Sang:** trạng thái hóa đơn và quy trình hủy/hoàn kho.
- **Sang ↔ Trâm:** khóa ngoại và quan hệ giữa khách hàng, hóa đơn, chi tiết.
- **Linh ↔ Huyền:** phân chia Q1–Q3 và Q4–Q6; tránh trùng truy vấn/view.
- **Huyền ↔ Quân:** thứ tự tạo hàm và view để khi chạy file không bị thiếu đối tượng.
- **Tất cả ↔ Quân:** định dạng đầu ra và cách tập hợp test vào `07_tests.sql`.

---

## 8. Quy cách báo cáo

Báo cáo viết theo khổ A4, Times New Roman cỡ 13, độ dài 20–35 trang chưa kể phụ lục.

| Mục báo cáo | Nội dung | Người phụ trách |
|---|---|---|
| Bìa | Mã đề tài, tên đề tài, thông tin học phần và thành viên | Lũy |
| 1 | Giới thiệu bài toán | Lũy |
| 2 | Phân tích nghiệp vụ, quy tắc R1–R9 | Lũy |
| 3 | Thiết kế CSDL: ERD, lược đồ quan hệ, ràng buộc | Trâm |
| 4.1a | Truy vấn Q1–Q3 và materialized view | Linh |
| 4.1b | Truy vấn Q4–Q6 và view thường | Huyền |
| 4.2a | Thủ tục nhập kho | Lũy |
| 4.2b | Thủ tục lập hóa đơn | Phúc |
| 4.2c | Thủ tục hủy hóa đơn | Sang |
| 4.2d | Thủ tục thêm khách hàng | Quân |
| 4.3a | Hàm doanh thu | Linh |
| 4.3b | Hàm tra cứu hàng hóa, thành tiền | Huyền |
| 4.3c | Hàm tồn kho | Trâm |
| 4.4a | Trigger kiểm soát hàng hóa | Lũy |
| 4.4b | Trigger trừ kho | Trâm |
| 4.4c | Trigger kiểm soát chi tiết hóa đơn | Sang |
| 4.4d | Trigger chặn xóa khách hàng | Quân |
| 5 | Câu hỏi trọng tâm và 3 kịch bản A/B/C | Phúc |
| 6 | Kết luận, hạn chế, hướng mở rộng | Huyền |
| 7 | Tài liệu tham khảo | Sang |
| Phụ lục mã nguồn | Toàn bộ mã SQL | Linh tổng hợp/định dạng |
| Phụ lục kiểm thử | Lệnh chạy, kết quả mong đợi, kết quả thực tế, log | Quân tổng hợp |

Mỗi đối tượng SQL trong mục 4 cần trình bày:
1. Mục đích.
2. Quy tắc nghiệp vụ được hiện thực.
3. Đoạn mã chính và giải thích.
4. Bảng kiểm thử gồm lệnh, kết quả mong đợi và kết quả thực tế.

Mã nguồn dài đưa vào phụ lục. Nội dung báo cáo phải khớp với phiên bản SQL thực tế đã kiểm thử.

---

## 9. Ba kịch bản minh chứng câu hỏi trọng tâm

Phúc chuẩn bị ba mặt hàng mẫu có tồn kho ban đầu là 100 đơn vị mỗi mặt hàng (hoặc chọn số liệu khác nhưng phải ghi rõ và dùng nhất quán).

| Kịch bản | Thao tác | Kết quả cần chứng minh |
|---|---|---|
| A – Đủ hàng | Bán 5 hàng 1, 10 hàng 2, 20 hàng 3 | Hóa đơn được lập; tồn lần lượt còn 95, 90, 80 |
| B – Thiếu một mặt hàng | Bán 5 hàng 1, 10 hàng 2, 500 hàng 3 | Lệnh lập hóa đơn thất bại; không có hóa đơn mới được giữ lại; tồn cả 3 mặt hàng không đổi so với trước kịch bản |
| C – Hủy hóa đơn | Hủy hóa đơn được tạo ở A | Hóa đơn chuyển `da_huy`; tồn kho được hoàn lại như trước khi bán |

Cần lưu ảnh chụp hoặc log truy vấn tồn kho và trạng thái hóa đơn trước/sau mỗi kịch bản để đưa vào báo cáo.

---

## 10. Checklist hoàn thành và nộp bài

### Cơ sở dữ liệu và SQL
- [ ] Có tối thiểu 6 bảng, khóa chính, khóa ngoại và ràng buộc phù hợp.
- [ ] Có dữ liệu mẫu đủ để chạy các truy vấn và kịch bản.
- [ ] Có tối thiểu 6 truy vấn theo các dạng yêu cầu.
- [ ] Có tối thiểu 2 view, trong đó có 1 materialized view.
- [ ] Có tối thiểu 3 thủ tục.
- [ ] Có tối thiểu 3 hàm (không tính hàm trigger).
- [ ] Có tối thiểu 3 trigger, bao phủ INSERT/UPDATE/DELETE và BEFORE/AFTER.
- [ ] Mỗi đối tượng có ít nhất 2 ca kiểm thử.
- [ ] Có đủ kết quả 3 kịch bản A/B/C.
- [ ] Chạy được toàn bộ file SQL theo đúng thứ tự trên database trống.

### Tài liệu và sản phẩm
- [ ] Có `README.md` hướng dẫn cấu trúc và cách chạy.
- [ ] Có ảnh ERD.
- [ ] Có báo cáo PDF đúng định dạng và độ dài.
- [ ] Có phụ lục mã nguồn và log kiểm thử.
- [ ] Có slide thuyết trình.
- [ ] Có tệp backup tạo bằng `pg_dump -Fc`.
- [ ] Đã thử phục hồi backup bằng `pg_restore`.
- [ ] Đã kiểm tra nội dung repository và gói nộp cuối cùng.

### Cấu trúc gói nộp

```text
Nhom<XX>_DT01.zip
├── Bao_cao_DT01.pdf
├── database/
│   ├── 01_schema.sql
│   ├── 02_data.sql
│   ├── 03_queries_views.sql
│   ├── 04_procedures.sql
│   ├── 05_functions.sql
│   ├── 06_triggers.sql
│   ├── 07_tests.sql
│   └── README.md
├── database.backup
├── database_erd.png
└── Slide_DT01.pdf
```

**Nguyên tắc cuối cùng:** Mỗi thành viên bàn giao đúng phần SQL, ca kiểm thử và nội dung báo cáo được phân công. Các phần có quan hệ phụ thuộc phải thống nhất tên bảng/cột, tham số và thứ tự chạy trước khi tích hợp. Không tự ý thay đổi cấu trúc CSDL hoặc ghi đè phần việc của thành viên khác.
