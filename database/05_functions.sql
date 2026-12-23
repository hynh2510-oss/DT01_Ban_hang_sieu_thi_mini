-- ============================================================================
-- De tai DT01: Xay dung co so du lieu ban hang sieu thi mini
-- File: 05_functions.sql
-- Phan cua Tram: fn_ton_kho (cac ham khac do thanh vien phu trach bo sung)
-- Thu tu chay: 01_schema.sql -> 02_data.sql -> 05_functions.sql -> 06_triggers.sql
-- ============================================================================

SET client_encoding = 'UTF8';

-- ============================================================================
-- PHAN CUA TRAM: Ham tra cuu ton kho hien tai
-- Muc dich: Nhan ma hang va tra ve so luong ton kho hien tai; tra NULL neu
--           ma hang khong ton tai (hoac tham so NULL).
-- Phan loai: STABLE vi ham chi doc du lieu bang hang_hoa, khong thay doi CSDL
--            va cho ket qua on dinh trong pham vi mot cau lenh truy van.
-- ============================================================================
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

-- ============================================================================
-- fn_tra_cuu_hang_hoa, fn_thanh_tien
-- ============================================================================

-- Tac gia: Phan Thi Thanh Huyen
-- fn_tra_cuu_hang_hoa: tim hang theo tu khoa trong ten hang (khong phan biet hoa/thuong)
-- Phan loai: STABLE vi chi doc bang hang_hoa va danh_muc
CREATE OR REPLACE FUNCTION fn_tra_cuu_hang_hoa(p_tu_khoa TEXT DEFAULT '')
RETURNS TABLE (
    ma_hang      INT,
    ten_hang     VARCHAR(150),
    ten_danh_muc VARCHAR(100),
    don_gia      NUMERIC(12, 2),
    ton_kho      INT
)
LANGUAGE sql
STABLE
AS $$
    SELECT hh.ma_hang, hh.ten_hang, dm.ten_danh_muc, hh.don_gia, hh.ton_kho
    FROM hang_hoa hh
    JOIN danh_muc dm ON dm.ma_danh_muc = hh.ma_danh_muc
    WHERE hh.ten_hang ILIKE '%' || COALESCE(p_tu_khoa, '') || '%'
    ORDER BY hh.ma_hang;
$$;
-- Tac gia: Phan Thi Thanh Huyen
-- fn_thanh_tien: tich so luong x don gia
-- Phan loai: IMMUTABLE vi ket qua chi phu thuoc tham so, khong doc bang
CREATE OR REPLACE FUNCTION fn_thanh_tien(p_so_luong INT, p_don_gia NUMERIC)
RETURNS NUMERIC
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT p_so_luong * p_don_gia;
$$;

-- ============================================================================
-- File: 05_functions.sql (phan cua Linh): fn_doanh_thu
-- Them vao cuoi file 05_functions.sql (sau fn_ton_kho cua Tram).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- fn_doanh_thu(p_tu_ngay, p_den_ngay): tong doanh thu cua cac hoa don 'da_lap'
-- co ngay lap trong khoang [p_tu_ngay, p_den_ngay], tinh tron ngay ket thuc.
-- Tra 0 neu khong co hoa don; bao loi neu tham so NULL hoac tu_ngay > den_ngay.
-- Phan loai: STABLE vi chi doc bang hoa_don, khong thay doi du lieu.
-- ----------------------------------------------------------------------------
-- Tac gia: Linh
CREATE OR REPLACE FUNCTION fn_doanh_thu(p_tu_ngay DATE, p_den_ngay DATE)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_doanh_thu NUMERIC;
BEGIN
    IF p_tu_ngay IS NULL OR p_den_ngay IS NULL THEN
        RAISE EXCEPTION 'Ngay bat dau va ngay ket thuc khong duoc de trong.';
    END IF;

    IF p_tu_ngay > p_den_ngay THEN
        RAISE EXCEPTION 'Ngay bat dau (%) lon hon ngay ket thuc (%).',
            p_tu_ngay, p_den_ngay;
    END IF;

    SELECT COALESCE(SUM(tong_tien), 0)
      INTO v_doanh_thu
      FROM hoa_don
     WHERE trang_thai = 'da_lap'
       AND ngay_lap >= p_tu_ngay
       AND ngay_lap <  p_den_ngay + 1;   -- tron ngay ket thuc

    RETURN v_doanh_thu;
END;
$$;
