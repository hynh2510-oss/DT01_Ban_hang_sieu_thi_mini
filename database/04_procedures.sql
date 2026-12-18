-- ============================================================================
-- De tai DT01: Xay dung co so du lieu ban hang sieu thi mini
-- File: 04_procedures.sql
-- Phan cua Sang: sp_huy_hoa_don (cac thu tuc khac do Luy, Phuc, Quan bo sung)
-- Thu tu chay: 01_schema.sql -> 02_data.sql -> 04_procedures.sql -> 05_functions.sql -> 06_triggers.sql
-- ============================================================================

SET client_encoding = 'UTF8';

-- ============================================================================
-- PHAN CUA SANG: Thu tuc huy hoa don va hoan kho
-- Muc dich: Chuyen hoa don tu trang thai 'da_lap' sang 'da_huy', dong thoi
--           hoan tra toan bo so luong hang trong chi_tiet_hoa_don ve hang_hoa.
--           Giu nguyen cac dong chi_tiet_hoa_don de bao toan lich su doi soat.
-- Quy tac nghiep vu: R7 (chi huy hoa don 'da_lap', huy xong hoan kho, khong huy trung).
-- Tham so:
--   - p_ma_hoa_don (INT): Ma hoa don can huy.
--   - p_thong_bao (INOUT TEXT): Tra ve thong bao ket qua thuc hien.
-- ============================================================================
-- Tac gia: Sang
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

    -- Khoa dong hoa don de tranh huy dong thoi hoac sua doi song song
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

    -- Khoa cac dong hang_hoa theo thu tu ma_hang tang dan de tranh deadlock
    PERFORM 1
       FROM hang_hoa hh
       JOIN chi_tiet_hoa_don ct ON ct.ma_hang = hh.ma_hang
      WHERE ct.ma_hoa_don = p_ma_hoa_don
      ORDER BY hh.ma_hang
      FOR UPDATE OF hh;

    -- Hoan kho bang cach cong lai so_luong tu chi_tiet_hoa_don vao ton_kho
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

    -- Cap nhat trang thai hoa don sang 'da_huy', khong sua/xoa chi_tiet_hoa_don
    UPDATE hoa_don
       SET trang_thai = 'da_huy'
     WHERE ma_hoa_don = p_ma_hoa_don;

    p_thong_bao := format(
        'Huy hoa don ma %s thanh cong; da hoan kho %s mat hang (tong %s don vi).',
        p_ma_hoa_don, v_so_mat_hang, v_tong_so_luong
    );
END;
$$;
