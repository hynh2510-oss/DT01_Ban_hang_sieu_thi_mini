# NỘI DUNG BÁO CÁO PHẦN PHỤ TRÁCH CỦA TRÂM (ĐỀ TÀI DT01)

> **Ghi chú định dạng khi đưa vào file Word/PDF chung của nhóm:**  
> Khổ giấy **A4**, phông chữ **Times New Roman**, cỡ chữ **13** (mã nguồn minh họa đặt cỡ 10–11 trong khung monospace; toàn bộ mã nguồn dài đặt ở phần Phụ lục theo quy định mục 8 của README và đề bài).

---

## 3. Thiết kế cơ sở dữ liệu

### 3.1. Sơ đồ thực thể kết hợp (ERD)

*(Chèn hình ảnh `erd/database_erd.png` vào vị trí này trong văn bản báo cáo)*

![Sơ đồ thực thể kết hợp (ERD) đề tài DT01](../erd/database_erd.png)

Cơ sở dữ liệu bán hàng siêu thị mini được thiết kế trên hệ quản trị cơ sở dữ liệu **PostgreSQL 18**, gồm **6 bảng** có quan hệ chặt chẽ, đáp ứng chuẩn hóa (3NF) và bảo toàn lịch sử giao dịch bán hàng – nhập kho:

1. **`danh_muc`** — **`hang_hoa`** (`1 : N`): Mỗi danh mục quản lý 0 hoặc nhiều mặt hàng; mỗi mặt hàng bắt buộc thuộc đúng 1 danh mục.
2. **`hang_hoa`** — **`phieu_nhap_kho`** (`1 : N`): Mỗi mặt hàng có thể có 0 hoặc nhiều lần nhập kho theo từng đợt.
3. **`khach_hang`** — **`hoa_don`** (`1 : N`): Mỗi khách hàng có thể lập 0 hoặc nhiều hóa đơn bán hàng.
4. **`hoa_don`** — **`chi_tiet_hoa_don`** (`1 : N`): Mỗi hóa đơn gồm ít nhất 1 dòng chi tiết mặt hàng.
5. **`hang_hoa`** — **`chi_tiet_hoa_don`** (`1 : N`): Mỗi mặt hàng có thể xuất hiện trong 0 hoặc nhiều dòng chi tiết hóa đơn; mỗi mặt hàng chỉ xuất hiện tối đa 1 lần trong cùng một hóa đơn nhờ khóa chính kép `(ma_hoa_don, ma_hang)`.

---

### 3.2. Lược đồ quan hệ

Các quan hệ của cơ sở dữ liệu được biểu diễn như sau (thuộc tính **gạch chân** là khóa chính, thuộc tính kèm `(FK)` là khóa ngoại):

- **`danh_muc`**(<u>`ma_danh_muc`</u>, `ten_danh_muc`, `mo_ta`, `ngay_tao`)
- **`hang_hoa`**(<u>`ma_hang`</u>, `ten_hang`, `ma_danh_muc` *(FK → danh_muc)*, `don_vi_tinh`, `don_gia`, `ton_kho`, `ngay_tao`)
- **`khach_hang`**(<u>`ma_khach`</u>, `ho_ten`, `so_dien_thoai`, `dia_chi`, `ngay_dang_ky`)
- **`hoa_don`**(<u>`ma_hoa_don`</u>, `ma_khach` *(FK → khach_hang)*, `ngay_lap`, `tong_tien`, `trang_thai`, `ghi_chu`)
- **`chi_tiet_hoa_don`**(<u>`ma_hoa_don`</u> *(FK → hoa_don)*, <u>`ma_hang`</u> *(FK → hang_hoa)*, `so_luong`, `don_gia_ban`)
- **`phieu_nhap_kho`**(<u>`ma_phieu_nhap`</u>, `ma_hang` *(FK → hang_hoa)*, `so_luong`, `don_gia_nhap`, `ngay_nhap`, `ghi_chu`)

#### Mô tả chi tiết các bảng

1. **Bảng `danh_muc`**

| Tên cột | Kiểu dữ liệu | Ràng buộc | Ý nghĩa |
|---|---|---|---|
| `ma_danh_muc` | `INT` | `PRIMARY KEY`, `IDENTITY` | Mã định danh danh mục tự tăng |
| `ten_danh_muc` | `VARCHAR(100)` | `NOT NULL`, `UNIQUE`, không rỗng | Tên danh mục hàng hóa |
| `mo_ta` | `TEXT` | Cho phép `NULL` | Mô tả chi tiết danh mục |
| `ngay_tao` | `TIMESTAMP` | `NOT NULL`, `DEFAULT LOCALTIMESTAMP` | Thời điểm tạo danh mục |

2. **Bảng `hang_hoa`**

| Tên cột | Kiểu dữ liệu | Ràng buộc | Ý nghĩa |
|---|---|---|---|
| `ma_hang` | `INT` | `PRIMARY KEY`, `IDENTITY` | Mã định danh mặt hàng tự tăng |
| `ten_hang` | `VARCHAR(150)` | `NOT NULL`, `UNIQUE`, không rỗng | Tên mặt hàng |
| `ma_danh_muc` | `INT` | `NOT NULL`, `FK → danh_muc(ma_danh_muc)` | Mã danh mục chứa mặt hàng |
| `don_vi_tinh` | `VARCHAR(30)` | `NOT NULL`, `DEFAULT 'Cái'`, không rỗng | Đơn vị tính (Chai, Hộp, Gói, Lon, Kg…) |
| `don_gia` | `NUMERIC(12,2)` | `NOT NULL`, `CHECK (don_gia > 0)` | Đơn giá bán niêm yết hiện hành |
| `ton_kho` | `INT` | `NOT NULL`, `DEFAULT 0`, `CHECK (ton_kho >= 0)` | Số lượng tồn kho hiện tại |
| `ngay_tao` | `TIMESTAMP` | `NOT NULL`, `DEFAULT LOCALTIMESTAMP` | Thời điểm tạo mặt hàng |

3. **Bảng `khach_hang`**

| Tên cột | Kiểu dữ liệu | Ràng buộc | Ý nghĩa |
|---|---|---|---|
| `ma_khach` | `INT` | `PRIMARY KEY`, `IDENTITY` | Mã định danh khách hàng |
| `ho_ten` | `VARCHAR(100)` | `NOT NULL`, không rỗng | Họ và tên khách hàng |
| `so_dien_thoai` | `VARCHAR(15)` | `UNIQUE`, `NULL` hoặc không rỗng | Số điện thoại liên hệ |
| `dia_chi` | `VARCHAR(255)` | Cho phép `NULL` | Địa chỉ khách hàng |
| `ngay_dang_ky` | `DATE` | `NOT NULL`, `DEFAULT CURRENT_DATE` | Ngày đăng ký thành viên |

4. **Bảng `hoa_don`**

| Tên cột | Kiểu dữ liệu | Ràng buộc | Ý nghĩa |
|---|---|---|---|
| `ma_hoa_don` | `INT` | `PRIMARY KEY`, `IDENTITY` | Mã định danh hóa đơn |
| `ma_khach` | `INT` | `NOT NULL`, `FK → khach_hang(ma_khach)` | Khách hàng mua hàng |
| `ngay_lap` | `TIMESTAMP` | `NOT NULL`, `DEFAULT LOCALTIMESTAMP` | Ngày giờ lập hóa đơn |
| `tong_tien` | `NUMERIC(14,2)` | `NOT NULL`, `DEFAULT 0`, `CHECK (tong_tien >= 0)` | Tổng thành tiền của hóa đơn |
| `trang_thai` | `VARCHAR(20)` | `NOT NULL`, `DEFAULT 'da_lap'`, `IN ('da_lap','da_huy')` | Trạng thái hóa đơn |
| `ghi_chu` | `TEXT` | Cho phép `NULL` | Ghi chú hóa đơn / lý do hủy |

5. **Bảng `chi_tiet_hoa_don`**

| Tên cột | Kiểu dữ liệu | Ràng buộc | Ý nghĩa |
|---|---|---|---|
| `ma_hoa_don` | `INT` | `PK`, `NOT NULL`, `FK → hoa_don(ma_hoa_don)` | Mã hóa đơn |
| `ma_hang` | `INT` | `PK`, `NOT NULL`, `FK → hang_hoa(ma_hang)` | Mã mặt hàng |
| `so_luong` | `INT` | `NOT NULL`, `CHECK (so_luong > 0)` | Số lượng bán trong hóa đơn |
| `don_gia_ban` | `NUMERIC(12,2)` | `NOT NULL`, `CHECK (don_gia_ban > 0)` | Đơn giá tại thời điểm bán |

6. **Bảng `phieu_nhap_kho`**

| Tên cột | Kiểu dữ liệu | Ràng buộc | Ý nghĩa |
|---|---|---|---|
| `ma_phieu_nhap` | `INT` | `PRIMARY KEY`, `IDENTITY` | Mã phiếu nhập kho |
| `ma_hang` | `INT` | `NOT NULL`, `FK → hang_hoa(ma_hang)` | Mặt hàng được nhập kho |
| `so_luong` | `INT` | `NOT NULL`, `CHECK (so_luong > 0)` | Số lượng nhập thêm |
| `don_gia_nhap` | `NUMERIC(12,2)` | Cho phép `NULL`, `CHECK (> 0)` | Đơn giá nhập (nếu có) |
| `ngay_nhap` | `TIMESTAMP` | `NOT NULL`, `DEFAULT LOCALTIMESTAMP` | Thời điểm nhập kho |
| `ghi_chu` | `TEXT` | Cho phép `NULL` | Ghi chú đợt nhập |

---

### 3.3. Ràng buộc toàn vẹn, chỉ mục và dữ liệu mẫu

#### Ràng buộc toàn vẹn mức lược đồ (`01_schema.sql`)
- **Toàn vẹn thực thể (Entity Integrity):** Mỗi bảng đều có khóa chính (`GENERATED BY DEFAULT AS IDENTITY`); riêng `chi_tiet_hoa_don` sử dụng khóa chính kép `(ma_hoa_don, ma_hang)` nhằm bảo đảm một mặt hàng không bị tách thành nhiều dòng trùng lặp trong cùng một hóa đơn.
- **Toàn vẹn tham chiếu (Referential Integrity):** Tất cả khóa ngoại đều cài đặt `ON UPDATE RESTRICT ON DELETE RESTRICT` để ngăn xóa cứng danh mục còn hàng hóa, hàng hóa đã phát sinh giao dịch hoặc khách hàng đã có hóa đơn.
- **Toàn vẹn miền giá trị & quy tắc nghiệp vụ (`CHECK`, `NOT NULL`, `UNIQUE`):**
  - Không chấp nhận chuỗi rỗng/toàn khoảng trắng cho `ten_danh_muc`, `ten_hang`, `don_vi_tinh`, `ho_ten`, `so_dien_thoai` (khi khác `NULL`).
  - Giá bán (`don_gia`, `don_gia_ban`), đơn giá nhập (`don_gia_nhap`), số lượng giao dịch (`so_luong`) đều bắt buộc `> 0`.
  - Tồn kho (`ton_kho`) và tổng tiền (`tong_tien`) bắt buộc `>= 0`.
  - Trạng thái hóa đơn (`trang_thai`) chỉ nhận hai giá trị hợp lệ `'da_lap'` hoặc `'da_huy'`.
  - Các giá trị `ten_danh_muc`, `ten_hang`, `so_dien_thoai` được gắn ràng buộc `UNIQUE`.
- **Chỉ mục tối ưu (`INDEX`):** Tạo 7 chỉ mục trên các khóa ngoại và cột thường xuyên lọc/thống kê theo thời gian gồm `hang_hoa(ma_danh_muc)`, `hoa_don(ma_khach)`, `hoa_don(ngay_lap)`, `hoa_don(trang_thai)`, `chi_tiet_hoa_don(ma_hang)`, `phieu_nhap_kho(ma_hang)` và `phieu_nhap_kho(ngay_nhap)`.

#### Quy mô dữ liệu mẫu sinh bằng `generate_series` (`02_data.sql`)
File `02_data.sql` được chạy trước `06_triggers.sql` và sinh dữ liệu nhất quán 100% giữa nhập – xuất – tồn (`so_mat_hang_lech_ton = 0`):

| Bảng | Số dòng thực tế | Ghi chú phục vụ kiểm thử nhóm |
|---|---:|---|
| `danh_muc` | 20 | Đạt tối thiểu ≥ 20 dòng danh mục |
| `hang_hoa` | 40 | `ma_hang` 1, 2, 3 có `ton_kho = 100` (cho 3 kịch bản A/B/C); mã 34–37 tồn thấp (cho Q4); mã 38–40 chưa bán (cho Q3) |
| `khach_hang` | 60 | Khách hàng 1–55 đã có hóa đơn; khách hàng 56–60 chưa phát sinh hóa đơn (phục vụ Q3 và kiểm thử xóa khách hàng) |
| `hoa_don` | 220 | Gồm 200 hóa đơn `'da_lap'` và 20 hóa đơn `'da_huy'` phân bố trong khoảng 82 ngày gần nhất |
| `chi_tiet_hoa_don` | 660 | Mỗi hóa đơn có 3 mặt hàng phân biệt; `tong_tien` khớp chính xác tổng thành tiền các dòng chi tiết |
| `phieu_nhap_kho` | 80 | 2 đợt nhập cho mỗi mặt hàng; bảo toàn `ton_kho = tổng nhập - tổng bán ('da_lap')` |

---

## 4.3c. Hàm `fn_ton_kho` (CLO3)

1. **Mục đích:**  
   Tra cứu nhanh số lượng tồn kho hiện tại của một mặt hàng dựa trên `ma_hang`. Trả về số nguyên `INT` là `ton_kho` nếu mặt hàng tồn tại, hoặc trả về `NULL` nếu `ma_hang` không tồn tại hoặc tham số truyền vào là `NULL`.

2. **Quy tắc nghiệp vụ được hiện thực:**  
   Hỗ trợ tra cứu kiểm tra tồn kho phục vụ quy tắc **R2** (theo dõi tồn kho không âm) và kiểm chứng trạng thái tồn kho trước/sau các thao tác nhập – bán – hủy hóa đơn.

3. **Đoạn mã chính và giải thích:**

```sql
-- Tac gia: Đoàn Thùy Thảo Trâm
CREATE OR REPLACE FUNCTION fn_ton_kho(p_ma_hang INT)
RETURNS INT
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_ton_kho INT;
BEGIN
    IF p_ma_hang IS NULL THEN
        RETURN NULL;
    END IF;

    SELECT ton_kho
      INTO v_ton_kho
      FROM hang_hoa
     WHERE ma_hang = p_ma_hang;

    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    RETURN v_ton_kho;
END;
$$;
```

- **Giải thích mức ổn định (`STABLE`):** Hàm được khai báo `STABLE` vì thực hiện đọc bảng `hang_hoa` (nên không thể là `IMMUTABLE` do tồn kho thay đổi theo giao dịch), đồng thời không làm thay đổi dữ liệu và cho kết quả nhất quán đối với cùng một đối số trong phạm vi một câu lệnh SQL. Điều này cho phép bộ tối ưu truy vấn của PostgreSQL xử lý hàm hiệu quả hơn so với mức mặc định `VOLATILE`.
- **Xử lý biên:** Khi `p_ma_hang` là `NULL` hoặc không tìm thấy trong `hang_hoa` (`IF NOT FOUND`), hàm chủ động trả về `NULL` thay vì phát sinh lỗi.

4. **Bảng kiểm thử `fn_ton_kho` (thực thi trên PostgreSQL 18.7):**

| Mã ca | Lệnh kiểm thử | Kết quả mong đợi | Kết quả thực tế | Đánh giá |
|---|---|---|---|---|
| `TC_FN_01` | `SELECT fn_ton_kho(1);` | Trả về `100` (khớp tồn kho mẫu mặt hàng 1) | `100` (`PASS [TC_FN_01]`) | Đạt |
| `TC_FN_02` | `SELECT fn_ton_kho(34);` | Trả về `5` (mặt hàng tồn kho thấp) | `5` (`PASS [TC_FN_02]`) | Đạt |
| `TC_FN_03` | `SELECT fn_ton_kho(999999);` | Trả về `NULL` (mã hàng không tồn tại) | `NULL` (`PASS [TC_FN_03]`) | Đạt |
| `TC_FN_04` | `SELECT fn_ton_kho(NULL);` | Trả về `NULL` (tham số đầu vào rỗng) | `NULL` (`PASS [TC_FN_04]`) | Đạt |

---

## 4.4b. Trigger `trg_tru_kho` (CLO4)

1. **Mục đích:**  
   Tự động trừ số lượng `ton_kho` trong bảng `hang_hoa` ngay sau khi một dòng mới được chèn vào `chi_tiet_hoa_don` (`AFTER INSERT`), đồng thời chặn đứng thao tác bán hàng nếu mặt hàng không đủ tồn kho hoặc hóa đơn cha ở trạng thái không hợp lệ.

2. **Quy tắc nghiệp vụ được hiện thực:**  
   - **R2:** Tồn kho không bao giờ âm.  
   - **R5:** Nếu bất kỳ mặt hàng nào trong hóa đơn thiếu tồn kho thì phát sinh ngoại lệ để PostgreSQL rollback toàn bộ lệnh/giao dịch lập hóa đơn, không để lại hóa đơn dở dang và không trừ kho các mặt hàng đứng trước.  
   - **R6:** Chỉ trigger `trg_tru_kho` mới thực hiện trừ kho khi phát sinh bán hàng (tách biệt trách nhiệm với `sp_lap_hoa_don` để tránh trừ kho hai lần).

3. **Đoạn mã chính và giải thích:**

```sql
-- Tac gia: Đoàn Thùy Thảo Trâm
CREATE OR REPLACE FUNCTION trg_fn_tru_kho()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_trang_thai   VARCHAR(20);
    v_ten_hang     VARCHAR(150);
    v_ton_hien_tai INT;
BEGIN
    SELECT trang_thai
      INTO v_trang_thai
      FROM hoa_don
     WHERE ma_hoa_don = NEW.ma_hoa_don;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Hoa don ma % khong ton tai.', NEW.ma_hoa_don;
    END IF;

    IF v_trang_thai = 'da_huy' THEN
        RAISE EXCEPTION 'Khong the them chi tiet vao hoa don ma % da bi huy.', NEW.ma_hoa_don;
    END IF;

    UPDATE hang_hoa
       SET ton_kho = ton_kho - NEW.so_luong
     WHERE ma_hang = NEW.ma_hang
       AND ton_kho >= NEW.so_luong;

    IF NOT FOUND THEN
        SELECT ten_hang, ton_kho
          INTO v_ten_hang, v_ton_hien_tai
          FROM hang_hoa
         WHERE ma_hang = NEW.ma_hang;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Mat hang ma % khong ton tai.', NEW.ma_hang;
        ELSE
            RAISE EXCEPTION 'Mat hang "%" (ma %) khong du ton kho: ton hien tai %, yeu cau ban %.',
                v_ten_hang, NEW.ma_hang, v_ton_hien_tai, NEW.so_luong;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

-- Tac gia: Đoàn Thùy Thảo Trâm
CREATE TRIGGER trg_tru_kho
    AFTER INSERT ON chi_tiet_hoa_don
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_tru_kho();
```

- **Giải thích kỹ thuật:**
  - Trigger gắn tại thời điểm `AFTER INSERT` trên `chi_tiet_hoa_don` (`FOR EACH ROW`), dùng biến `NEW` để đọc `NEW.ma_hoa_don`, `NEW.ma_hang`, `NEW.so_luong`.
  - Lệnh `UPDATE hang_hoa SET ton_kho = ton_kho - NEW.so_luong WHERE ma_hang = NEW.ma_hang AND ton_kho >= NEW.so_luong` vừa khóa dòng hàng hóa cần cập nhật, vừa kiểm tra điều kiện đủ tồn kho một cách **nguyên tử (atomic)**, tránh tình trạng tranh chấp đồng thời (race condition).
  - Nếu câu lệnh `UPDATE` không tác động vào dòng nào (`IF NOT FOUND`), hàm phân biệt rõ lỗi không tìm thấy mặt hàng hoặc không đủ tồn kho và gọi `RAISE EXCEPTION`. Ngoại lệ này buộc PostgreSQL hủy bỏ (rollback) toàn bộ câu lệnh `INSERT` hoặc thủ tục `CALL sp_lap_hoa_don(...)` đang chứa nó.

4. **Bảng kiểm thử `trg_tru_kho` (thực thi trên PostgreSQL 18.7):**

| Mã ca | Lệnh / Tình huống kiểm thử | Kết quả mong đợi | Kết quả thực tế | Đánh giá |
|---|---|---|---|---|
| `TC_TRG_01` | Chèn chi tiết bán `3` đơn vị `ma_hang = 4` (tồn ban đầu `89`) vào hóa đơn `'da_lap'` (trong giao dịch thử nghiệm có `ROLLBACK` sau kiểm tra) | Thêm thành công, `ton_kho` giảm đúng từ `89` xuống `86` | `PASS [TC_TRG_01]: Them chi tiet so luong 3 cho ma_hang 4 -> ton giam tu 89 xuong 86.` | Đạt |
| `TC_TRG_02` | Chèn chi tiết bán `999` đơn vị `ma_hang = 34` (tồn hiện tại `5`) | Trigger chặn bằng `RAISE EXCEPTION`, giao dịch rollback, tồn kho giữ nguyên `5` | `PASS [TC_TRG_02]: Da chan giao dich vuot ton kho ("Mat hang "Ức gà phi lê khay 500g" (ma 34) khong du ton kho: ton hien tai 5, yeu cau ban 999."). Ton van giu nguyen = 5.` | Đạt |
| `TC_TRG_03` | Chèn chi tiết vào hóa đơn `ma_hoa_don = 201` có `trang_thai = 'da_huy'` | Trigger chặn bằng `RAISE EXCEPTION`, tồn kho mặt hàng `40` giữ nguyên `65` | `PASS [TC_TRG_03]: Da chan them chi tiet vao hoa don da huy ("Khong the them chi tiet vao hoa don ma 201 da bi huy."). Ton van = 65.` | Đạt |
