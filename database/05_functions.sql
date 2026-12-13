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
