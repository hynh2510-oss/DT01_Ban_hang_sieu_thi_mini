-- ============================================================================
-- De tai DT01: Xay dung co so du lieu ban hang sieu thi mini
-- File: 06_triggers.sql
-- Phan cua Tram: trg_tru_kho (cac trigger khac do thanh vien phu trach bo sung)
-- Thu tu chay: 01_schema.sql -> 02_data.sql -> 05_functions.sql -> 06_triggers.sql
-- Luu y: Chay sau 02_data.sql de du lieu mau khong bi tru kho lan nua.
-- ============================================================================

SET client_encoding = 'UTF8';

-- ============================================================================
-- PHAN CUA TRAM: Trigger tru kho tu dong khi them chi tiet hoa don
-- Muc dich: Tu dong giam ton_kho cua mat hang khi chen dong chi_tiet_hoa_don
--           va chan thao tac neu hoa don khong hop le hoac khong du ton kho.
-- Quy tac nghiep vu: R2 (ton kho khong am), R5 (thieu ton -> rollback), R6 (chi
--                    trg_tru_kho moi tru kho khi ban).
-- Su kien: AFTER INSERT ON chi_tiet_hoa_don FOR EACH ROW
-- ============================================================================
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
    -- Kiem tra trang thai hoa don cha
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

    -- Cap nhat nguyen tu: chi tru kho khi ton_kho >= NEW.so_luong
    UPDATE hang_hoa
       SET ton_kho = ton_kho - NEW.so_luong
     WHERE ma_hang = NEW.ma_hang
       AND ton_kho >= NEW.so_luong;

    -- Neu khong cap nhat duoc dong nao: khong ton tai hoac thieu ton kho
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

DROP TRIGGER IF EXISTS trg_tru_kho ON chi_tiet_hoa_don;

-- Tac gia: Đoàn Thùy Thảo Trâm
CREATE TRIGGER trg_tru_kho
    AFTER INSERT ON chi_tiet_hoa_don
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_tru_kho();

-- ============================================================================
-- PHAN CUA SANG: Trigger kiem soat sua/xoa chi tiet hoa don
-- Muc dich: Ngan chan thao tac UPDATE hoac DELETE tren chi_tiet_hoa_don
--           neu hoa don cha da o trang thai 'da_huy'.
-- Quy tac nghiep vu: R8 (khong sua/xoa chi tiet cua hoa don da huy).
-- Su kien: BEFORE UPDATE OR DELETE ON chi_tiet_hoa_don FOR EACH ROW
-- ============================================================================
-- Tac gia: Sang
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

    -- Chan luon truong hop UPDATE doi ma_hoa_don sang hoa don khac da bi huy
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

DROP TRIGGER IF EXISTS trg_kiem_soat_chi_tiet ON chi_tiet_hoa_don;

-- Tac gia: Sang
CREATE TRIGGER trg_kiem_soat_chi_tiet
    BEFORE UPDATE OR DELETE ON chi_tiet_hoa_don
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_kiem_soat_chi_tiet();
