# NỘI DUNG BÁO CÁO PHẦN PHỤ TRÁCH CỦA SANG (ĐỀ TÀI DT01)

> **Ghi chú định dạng khi đưa vào file Word/PDF chung của nhóm:**  
> Khổ giấy **A4**, phông chữ **Times New Roman**, cỡ chữ **13** (đoạn mã minh họa đặt cỡ 10–11 trong khung chữ đơn cách; toàn bộ mã nguồn đầy đủ được đưa vào phần Phụ lục theo mục 8 của README).

---

## 4.2c. Thủ tục hủy hóa đơn (`sp_huy_hoa_don`)

### 1. Mục đích

Thủ tục `sp_huy_hoa_don` dùng để hủy một hóa đơn bán hàng đã lập trong hệ thống khi có sai sót hoặc khách hàng yêu cầu hoàn trả, thực hiện đồng bộ ba việc trong một giao dịch nguyên tử:

1. Chuyển trạng thái hóa đơn từ `'da_lap'` sang `'da_huy'`.
2. Hoàn trả đầy đủ số lượng từng mặt hàng đã bán trong `chi_tiet_hoa_don` cộng lại vào `hang_hoa.ton_kho`.
3. Giữ nguyên các dòng bản ghi trong `chi_tiet_hoa_don` để bảo toàn dấu vết kiểm tra và lịch sử đối soát kế toán.

Thủ tục nhận vào mã hóa đơn `p_ma_hoa_don` (`INT`) và trả về chuỗi kết quả qua tham số `INOUT p_thong_bao` (`TEXT DEFAULT NULL`).

### 2. Quy tắc nghiệp vụ được hiện thực

- **R7 (Hủy hóa đơn và hoàn kho):**
  - Chỉ cho phép hủy hóa đơn đang ở trạng thái `'da_lap'`.
  - Hóa đơn không tồn tại hoặc tham số mã hóa đơn `NULL` đều bị từ chối với thông báo lỗi rõ ràng.
  - Nếu hóa đơn đã ở trạng thái `'da_huy'`, thủ tục báo lỗi hủy trùng để ngăn việc hoàn kho nhiều lần cho cùng một hóa đơn.
  - Không sửa hay xóa các dòng chi tiết trong `chi_tiet_hoa_don` khi hủy hóa đơn.
- **Tính toàn vẹn đồng thời:**
  - Khóa dòng hóa đơn bằng `SELECT ... FOR UPDATE` ngay khi kiểm tra trạng thái.
  - Khóa các dòng `hang_hoa` liên quan theo thứ tự `ma_hang` tăng dần (`ORDER BY hh.ma_hang FOR UPDATE OF hh`) trước khi cộng trả tồn kho nhằm tránh xung đột khóa chéo (deadlock) với thủ tục lập hóa đơn `sp_lap_hoa_don`.
  - Không tự ý gọi `COMMIT` hoặc `ROLLBACK` bên trong thủ tục để mọi thao tác đều nằm trọn trong giao dịch gọi từ ngoài.

### 3. Đoạn mã chính và giải thích

```sql
CREATE OR REPLACE PROCEDURE sp_huy_hoa_don(
    IN    p_ma_hoa_don INT,
    INOUT p_thong_bao  TEXT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_trang_thai    VARCHAR(20);
    v_so_mat_hang   INT := 0;
    v_tong_so_luong INT := 0;
BEGIN
    IF p_ma_hoa_don IS NULL THEN
        RAISE EXCEPTION 'Ma hoa don khong duoc de trong (NULL).';
    END IF;

    SELECT trang_thai
      INTO v_trang_thai
      FROM hoa_don
     WHERE ma_hoa_don = p_ma_hoa_don
     FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Hoa don ma % khong ton tai.', p_ma_hoa_don;
    END IF;

    IF v_trang_thai = 'da_huy' THEN
        RAISE EXCEPTION 'Hoa don ma % da duoc huy truoc do, khong the huy trung.', p_ma_hoa_don;
    END IF;

    IF v_trang_thai <> 'da_lap' THEN
        RAISE EXCEPTION 'Hoa don ma % co trang thai "%" khong hop le de huy.',
            p_ma_hoa_don, v_trang_thai;
    END IF;

    PERFORM 1
       FROM hang_hoa hh
       JOIN chi_tiet_hoa_don ct ON ct.ma_hang = hh.ma_hang
      WHERE ct.ma_hoa_don = p_ma_hoa_don
      ORDER BY hh.ma_hang
      FOR UPDATE OF hh;

    UPDATE hang_hoa hh
       SET ton_kho = hh.ton_kho + ct.so_luong
      FROM chi_tiet_hoa_don ct
     WHERE ct.ma_hoa_don = p_ma_hoa_don
       AND hh.ma_hang = ct.ma_hang;

    GET DIAGNOSTICS v_so_mat_hang = ROW_COUNT;

    SELECT COALESCE(SUM(so_luong), 0)
      INTO v_tong_so_luong
      FROM chi_tiet_hoa_don
     WHERE ma_hoa_don = p_ma_hoa_don;

    UPDATE hoa_don
       SET trang_thai = 'da_huy'
     WHERE ma_hoa_don = p_ma_hoa_don;

    p_thong_bao := format(
        'Huy hoa don ma %s thanh cong; da hoan kho %s mat hang (tong %s don vi).',
        p_ma_hoa_don, v_so_mat_hang, v_tong_so_luong
    );
END;
$$;
```

**Giải thích cơ chế xử lý:**

- **Kiểm tra đầu vào và khóa hóa đơn:** Lệnh `SELECT trang_thai ... FOR UPDATE` vừa xác nhận hóa đơn có tồn tại hay không (`IF NOT FOUND`), vừa khóa dòng hóa đơn để hai phiên làm việc đồng thời không thể cùng đọc `'da_lap'` rồi cùng hoàn kho hai lần.
- **Hoàn kho tập hợp (`UPDATE ... FROM`):** Vì `(ma_hoa_don, ma_hang)` là khóa chính kép của `chi_tiet_hoa_don`, mỗi mặt hàng chỉ xuất hiện tối đa một dòng trong cùng một hóa đơn; do đó `UPDATE hang_hoa ... FROM chi_tiet_hoa_don` cộng chính xác `ct.so_luong` vào `hh.ton_kho` cho tất cả mặt hàng của hóa đơn trong một câu lệnh duy nhất.
- **Lưu ý tương tác với trigger:** Việc cập nhật `hoa_don.trang_thai = 'da_huy'` không sửa hoặc xóa `chi_tiet_hoa_don`, do đó hoàn toàn phù hợp với trigger `trg_kiem_soat_chi_tiet` và bảo toàn toàn bộ chi tiết hóa đơn phục vụ đối chiếu.

### 4. Bảng kiểm thử `sp_huy_hoa_don` (PostgreSQL 18.6)

| Mã ca | Kịch bản & lệnh kiểm thử | Kết quả mong đợi | Kết quả thực tế |
|---|---|---|---|
| `TC_HD_HUY_01` | Hủy hóa đơn hợp lệ (`ma_hoa_don = 1`, đang `'da_lap'`, gồm mã hàng `4` sl `2`, `11` sl `4`, `18` sl `1`): `CALL sp_huy_hoa_don(1, v_thong_bao);` | Trạng thái chuyển `'da_huy'`; tồn kho tăng lần lượt `89→91`, `46→50`, `63→64`; giữ nguyên 3 dòng chi tiết | **PASS** — Thông báo: `Huy hoa don ma 1 thanh cong; da hoan kho 3 mat hang (tong 7 don vi).`; tổng tồn tăng `198 → 205`, còn nguyên 3 dòng chi tiết |
| `TC_HD_HUY_02` | Hủy hóa đơn không tồn tại: `CALL sp_huy_hoa_don(999999, v_thong_bao);` | Báo lỗi hóa đơn không tồn tại, không thay đổi dữ liệu | **PASS** — Bị chặn với lỗi: `Hoa don ma 999999 khong ton tai.` |
| `TC_HD_HUY_03` | Hủy trùng hóa đơn đã hủy (`ma_hoa_don = 201` có sẵn `'da_huy'` và gọi lại lần 2 với `ma_hoa_don = 1` ngay sau khi hủy) | Báo lỗi hủy trùng, không hoàn kho lần thứ hai | **PASS** — Cả hai trường hợp bị chặn với lỗi `Hoa don ma ... da duoc huy truoc do, khong the huy trung.`; tồn kho `ma_hang = 4` giữ nguyên `91` |
| `TC_HD_HUY_04` | Truyền mã hóa đơn `NULL`: `CALL sp_huy_hoa_don(NULL, v_thong_bao);` | Báo lỗi tham số `NULL` | **PASS** — Bị chặn với lỗi: `Ma hoa don khong duoc de trong (NULL).` |

---

## 4.4c. Trigger kiểm soát chi tiết hóa đơn (`trg_kiem_soat_chi_tiet`)

### 1. Mục đích

Trigger `trg_kiem_soat_chi_tiet` gắn trên bảng `chi_tiet_hoa_don` nhằm bảo vệ tính bất biến của dữ liệu chi tiết thuộc các hóa đơn đã hủy (`trang_thai = 'da_huy'`), ngăn không cho sửa số lượng, sửa đơn giá bán, chuyển sang hóa đơn khác hoặc xóa dòng chi tiết sau khi hóa đơn đã hoàn kho.

### 2. Quy tắc nghiệp vụ được hiện thực

- **R8 (Không sửa/xóa chi tiết của hóa đơn đã hủy):**
  - Thực thi tại thời điểm `BEFORE UPDATE OR DELETE ON chi_tiet_hoa_don FOR EACH ROW`.
  - Trước khi cho phép `UPDATE` hoặc `DELETE`, hàm trigger `trg_fn_kiem_soat_chi_tiet()` truy vấn `trang_thai` của hóa đơn cha `OLD.ma_hoa_don` (và cả `NEW.ma_hoa_don` nếu thao tác `UPDATE` làm đổi mã hóa đơn).
  - Nếu hóa đơn đang có trạng thái `'da_huy'`, trigger ném ngoại lệ `RAISE EXCEPTION` để hủy thao tác và bảo toàn nguyên trạng dữ liệu.
  - Nếu hóa đơn còn hiệu lực (`'da_lap'`), trigger cho phép tiếp tục bằng cách trả về `OLD` khi `TG_OP = 'DELETE'` và trả về `NEW` khi `TG_OP = 'UPDATE'`.

### 3. Đoạn mã chính và giải thích

```sql
CREATE OR REPLACE FUNCTION trg_fn_kiem_soat_chi_tiet()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_trang_thai VARCHAR(20);
BEGIN
    SELECT trang_thai
      INTO v_trang_thai
      FROM hoa_don
     WHERE ma_hoa_don = OLD.ma_hoa_don;

    IF v_trang_thai = 'da_huy' THEN
        RAISE EXCEPTION 'Khong the % chi tiet cua hoa don ma % vi hoa don da bi huy.',
            CASE WHEN TG_OP = 'DELETE' THEN 'xoa' ELSE 'sua' END,
            OLD.ma_hoa_don;
    END IF;

    IF TG_OP = 'UPDATE' AND NEW.ma_hoa_don IS DISTINCT FROM OLD.ma_hoa_don THEN
        SELECT trang_thai
          INTO v_trang_thai
          FROM hoa_don
         WHERE ma_hoa_don = NEW.ma_hoa_don;

        IF v_trang_thai = 'da_huy' THEN
            RAISE EXCEPTION 'Khong the chuyen chi tiet sang hoa don ma % vi hoa don da bi huy.',
                NEW.ma_hoa_don;
        END IF;
    END IF;

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_kiem_soat_chi_tiet
    BEFORE UPDATE OR DELETE ON chi_tiet_hoa_don
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_kiem_soat_chi_tiet();
```

**Giải thích điểm kỹ thuật quan trọng:**

- **Vì sao dùng `BEFORE` thay vì `AFTER`:** Dùng `BEFORE UPDATE OR DELETE` giúp chặn ngay thao tác vi phạm trước khi PostgreSQL thực hiện ghi đổi hay xóa dòng trên đĩa, tránh chi phí ghi rồi mới rollback.
- **Giá trị trả về bắt buộc của trigger mức dòng (`FOR EACH ROW`):**
  - Với sự kiện `DELETE`, bản ghi `NEW` không tồn tại nên bắt buộc phải `RETURN OLD;` thì thao tác xóa hợp lệ mới được thực hiện.
  - Với sự kiện `UPDATE`, bắt buộc phải `RETURN NEW;` để giữ các giá trị mới cần cập nhật (nếu trả về `OLD` thì giá trị cập nhật sẽ bị bỏ qua, còn trả về `NULL` thì thao tác sẽ bị bỏ qua âm thầm).

### 4. Hạn chế và hướng mở rộng cần lưu ý

> **Lưu ý nghiệp vụ:** Ở phiên bản hiện tại của đề tài DT01, trigger `trg_kiem_soat_chi_tiet` chỉ ngăn chặn thao tác `UPDATE`/`DELETE` trên chi tiết của hóa đơn đã ở trạng thái `'da_huy'`. Đối với hóa đơn còn hiệu lực (`'da_lap'`), việc sửa `so_luong` hoặc xóa dòng trong `chi_tiet_hoa_don` hiện **chưa tự động điều chỉnh chênh lệch tồn kho** trong bảng `hang_hoa` và `hoa_don.tong_tien` (vì khi bán hàng, quy tắc R6 quy định trừ kho qua `trg_tru_kho` lúc `INSERT`).  
> **Hướng mở rộng:** Bổ sung trigger `AFTER UPDATE OR DELETE` trên `chi_tiet_hoa_don` cho hóa đơn `'da_lap'` để hoàn/trừ phần chênh lệch tồn kho và cập nhật lại `tong_tien` (hoặc áp dụng quy trình nghiệp vụ chặt chẽ: khóa không cho sửa/xóa trực tiếp hóa đơn đã lập, muốn điều chỉnh thì gọi `sp_huy_hoa_don` rồi lập hóa đơn mới qua `sp_lap_hoa_don`).

### 5. Bảng kiểm thử `trg_kiem_soat_chi_tiet` (PostgreSQL 18.6)

| Mã ca | Kịch bản & lệnh kiểm thử | Kết quả mong đợi | Kết quả thực tế |
|---|---|---|---|
| `TC_CT_01` | Sửa chi tiết của hóa đơn đã hủy (`ma_hoa_don = 201`, `ma_hang = 12`): `UPDATE chi_tiet_hoa_don SET so_luong = so_luong + 5 ...` | Bị trigger chặn, `so_luong` giữ nguyên `2` | **PASS** — Trigger báo lỗi `Khong the sua chi tiet cua hoa don ma 201 vi hoa don da bi huy.`; `so_luong` giữ nguyên `2` |
| `TC_CT_02` | Xóa chi tiết của hóa đơn đã hủy (`ma_hoa_don = 201`): `DELETE FROM chi_tiet_hoa_don WHERE ma_hoa_don = 201;` | Bị trigger chặn, giữ nguyên 3 dòng chi tiết | **PASS** — Trigger báo lỗi `Khong the xoa chi tiet cua hoa don ma 201 vi hoa don da bi huy.`; còn nguyên 3 dòng |
| `TC_CT_03` | Sửa và xóa chi tiết của hóa đơn còn hiệu lực `'da_lap'` (`ma_hoa_don = 2`) trong giao dịch thử nghiệm | Trigger cho phép `UPDATE` (trả `NEW`) và `DELETE` (trả `OLD`) thành công | **PASS** — Cập nhật `so_luong` từ `3 → 4` và xóa 1 dòng chi tiết thành công trên hóa đơn `'da_lap'` |

---

## 7. Tài liệu tham khảo

1. **PostgreSQL Global Development Group (2025).** *PostgreSQL 18 Documentation — Chapter 5: Data Definition (Constraints, Primary Keys, Foreign Keys, Indexes)*. Truy cập tại: https://www.postgresql.org/docs/18/ddl.html
2. **PostgreSQL Global Development Group (2025).** *PostgreSQL 18 Documentation — Chapter 13: Concurrency Control (Explicit Locking, `SELECT ... FOR UPDATE`, Transaction Isolation)*. Truy cập tại: https://www.postgresql.org/docs/18/explicit-locking.html
3. **PostgreSQL Global Development Group (2025).** *PostgreSQL 18 Documentation — Chapter 36: Triggers (`CREATE TRIGGER`, Trigger Functions in PL/pgSQL, `TG_OP`, `NEW`/`OLD`)*. Truy cập tại: https://www.postgresql.org/docs/18/triggers.html
4. **PostgreSQL Global Development Group (2025).** *PostgreSQL 18 Documentation — Chapter 38: SQL Function Volatility Categories (`IMMUTABLE`, `STABLE`, `VOLATILE`)*. Truy cập tại: https://www.postgresql.org/docs/18/xfunc-volatility.html
5. **PostgreSQL Global Development Group (2025).** *PostgreSQL 18 Documentation — Chapter 41: PL/pgSQL — SQL Procedural Language (Procedures, Functions, Error Trapping, `RAISE EXCEPTION`)*. Truy cập tại: https://www.postgresql.org/docs/18/plpgsql.html
6. **PostgreSQL Global Development Group (2025).** *PostgreSQL 18 Documentation — SQL Commands (`CREATE PROCEDURE`, `CALL`, `CREATE VIEW`, `CREATE MATERIALIZED VIEW`, `REFRESH MATERIALIZED VIEW`)*. Truy cập tại: https://www.postgresql.org/docs/18/sql-commands.html
7. **PostgreSQL Global Development Group (2025).** *PostgreSQL 18 Documentation — Client Applications (`psql`, `pg_dump`, `pg_restore`)*. Truy cập tại: https://www.postgresql.org/docs/18/reference-client.html
8. **Silberschatz, A., Korth, H. F., & Sudarshan, S. (2020).** *Database System Concepts* (7th ed.). McGraw-Hill Education. (Tài liệu tham khảo lý thuyết về chuẩn hóa 3NF, ràng buộc toàn vẹn, giao dịch ACID và điều khiển đồng thời).
9. **Tài liệu hướng dẫn học phần Hệ quản trị cơ sở dữ liệu (31241283) và đề cương đề tài DT01** — Bộ môn Hệ thống thông tin / Khoa Công nghệ thông tin.
