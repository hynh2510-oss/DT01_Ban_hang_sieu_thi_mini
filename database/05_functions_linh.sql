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
