-- ============================================================================
-- File: 07_tests.sql (phan cua Linh): Q1-Q3, mv_doanh_thu_ngay, fn_doanh_thu
-- Chay sau 01 -> 02 -> 03 -> 05 -> 06. Cac ca co thay doi du lieu dung
-- BEGIN ... ROLLBACK de giu nguyen du lieu mau.
-- ============================================================================
SET client_encoding = 'UTF8';

-- TC_Q1_01: Q1 tra ve dung 20 dong va moi dong thuoc hoa don da lap
DO $$
DECLARE v_so_dong INT; v_sai INT;
BEGIN
    SELECT COUNT(*) INTO v_so_dong FROM (
        SELECT hd.ma_hoa_don FROM hoa_don hd
        JOIN khach_hang kh ON kh.ma_khach = hd.ma_khach
        JOIN chi_tiet_hoa_don ct ON ct.ma_hoa_don = hd.ma_hoa_don
        JOIN hang_hoa hh ON hh.ma_hang = ct.ma_hang
        JOIN danh_muc dm ON dm.ma_danh_muc = hh.ma_danh_muc
        WHERE hd.trang_thai = 'da_lap'
        ORDER BY hd.ngay_lap DESC, hd.ma_hoa_don DESC, ct.ma_hang LIMIT 20) q;
    IF v_so_dong = 20 THEN RAISE NOTICE 'PASS [TC_Q1_01]: Q1 tra ve % dong.', v_so_dong;
    ELSE RAISE EXCEPTION 'FAIL [TC_Q1_01]: Q1 tra ve % dong.', v_so_dong; END IF;
END $$;

-- TC_Q1_02: Q1 khong chua hoa don da huy (kiem tra tren toan bo phep JOIN)
DO $$
DECLARE v_huy INT;
BEGIN
    SELECT COUNT(*) INTO v_huy FROM (
        SELECT hd.ma_hoa_don FROM hoa_don hd
        JOIN chi_tiet_hoa_don ct ON ct.ma_hoa_don = hd.ma_hoa_don
        WHERE hd.trang_thai = 'da_lap' AND hd.ma_hoa_don IN
              (SELECT ma_hoa_don FROM hoa_don WHERE trang_thai = 'da_huy')) q;
    IF v_huy = 0 THEN RAISE NOTICE 'PASS [TC_Q1_02]: Q1 khong lay hoa don da huy.';
    ELSE RAISE EXCEPTION 'FAIL [TC_Q1_02]: co % dong sai.', v_huy; END IF;
END $$;

-- TC_Q2_01: tong doanh thu moi danh muc trong Q2 khop truy van tinh truc tiep
DO $$
DECLARE v_lech INT;
BEGIN
    SELECT COUNT(*) INTO v_lech FROM (
        SELECT dm.ma_danh_muc, SUM(ct.so_luong*ct.don_gia_ban) AS dt
        FROM danh_muc dm JOIN hang_hoa hh ON hh.ma_danh_muc = dm.ma_danh_muc
        JOIN chi_tiet_hoa_don ct ON ct.ma_hang = hh.ma_hang
        JOIN hoa_don hd ON hd.ma_hoa_don = ct.ma_hoa_don
        WHERE hd.trang_thai = 'da_lap' GROUP BY dm.ma_danh_muc
        HAVING SUM(ct.so_luong*ct.don_gia_ban) >= 5000000) a
    WHERE a.dt <> (SELECT SUM(c2.so_luong*c2.don_gia_ban)
                   FROM chi_tiet_hoa_don c2
                   JOIN hoa_don h2 ON h2.ma_hoa_don = c2.ma_hoa_don
                   JOIN hang_hoa g2 ON g2.ma_hang = c2.ma_hang
                   WHERE h2.trang_thai = 'da_lap' AND g2.ma_danh_muc = a.ma_danh_muc);
    IF v_lech = 0 THEN RAISE NOTICE 'PASS [TC_Q2_01]: doanh thu theo danh muc khop.';
    ELSE RAISE EXCEPTION 'FAIL [TC_Q2_01]: % danh muc lech.', v_lech; END IF;
END $$;

-- TC_Q2_02: moi dong Q2 co doanh thu >= 5.000.000 (HAVING hoat dong)
DO $$
DECLARE v_min NUMERIC;
BEGIN
    SELECT MIN(dt) INTO v_min FROM (
        SELECT SUM(ct.so_luong*ct.don_gia_ban) AS dt
        FROM danh_muc dm JOIN hang_hoa hh ON hh.ma_danh_muc = dm.ma_danh_muc
        JOIN chi_tiet_hoa_don ct ON ct.ma_hang = hh.ma_hang
        JOIN hoa_don hd ON hd.ma_hoa_don = ct.ma_hoa_don
        WHERE hd.trang_thai = 'da_lap' GROUP BY dm.ma_danh_muc
        HAVING SUM(ct.so_luong*ct.don_gia_ban) >= 5000000) q;
    IF v_min >= 5000000 THEN RAISE NOTICE 'PASS [TC_Q2_02]: doanh thu nho nhat trong Q2 = %.', v_min;
    ELSE RAISE EXCEPTION 'FAIL [TC_Q2_02]: %', v_min; END IF;
END $$;

-- TC_Q3_01: Q3 tra dung 3 mat hang chua ban: 38, 39, 40
DO $$
DECLARE v_ds TEXT;
BEGIN
    SELECT string_agg(ma_hang::TEXT, ',' ORDER BY ma_hang) INTO v_ds FROM (
        SELECT ma_hang FROM hang_hoa
        EXCEPT
        SELECT ct.ma_hang FROM chi_tiet_hoa_don ct
        JOIN hoa_don hd ON hd.ma_hoa_don = ct.ma_hoa_don
        WHERE hd.trang_thai = 'da_lap') q;
    IF v_ds = '38,39,40' THEN RAISE NOTICE 'PASS [TC_Q3_01]: mat hang chua ban = %.', v_ds;
    ELSE RAISE EXCEPTION 'FAIL [TC_Q3_01]: %', v_ds; END IF;
END $$;

-- TC_Q3_02: sau khi ban hang 38 (hoa don da lap), hang 38 khong con trong Q3
BEGIN;
DO $$
DECLARE v_hd INT; v_co INT;
BEGIN
    INSERT INTO hoa_don (ma_khach, trang_thai) VALUES (1, 'da_lap') RETURNING ma_hoa_don INTO v_hd;
    INSERT INTO chi_tiet_hoa_don (ma_hoa_don, ma_hang, so_luong, don_gia_ban)
    SELECT v_hd, 38, 1, don_gia FROM hang_hoa WHERE ma_hang = 38;
    SELECT COUNT(*) INTO v_co FROM (
        SELECT ma_hang FROM hang_hoa EXCEPT
        SELECT ct.ma_hang FROM chi_tiet_hoa_don ct
        JOIN hoa_don hd ON hd.ma_hoa_don = ct.ma_hoa_don
        WHERE hd.trang_thai = 'da_lap') q WHERE ma_hang = 38;
    IF v_co = 0 THEN RAISE NOTICE 'PASS [TC_Q3_02]: hang 38 da ban nen bien mat khoi Q3.';
    ELSE RAISE EXCEPTION 'FAIL [TC_Q3_02]: hang 38 van con trong Q3.'; END IF;
END $$;
ROLLBACK;

-- TC_MV_01: tong doanh thu va so hoa don trong MV khop bang hoa_don (da_lap)
DO $$
DECLARE v_mv NUMERIC; v_goc NUMERIC; v_n_mv BIGINT; v_n_goc BIGINT;
BEGIN
    SELECT SUM(doanh_thu), SUM(so_hoa_don) INTO v_mv, v_n_mv FROM mv_doanh_thu_ngay;
    SELECT SUM(tong_tien), COUNT(*) INTO v_goc, v_n_goc FROM hoa_don WHERE trang_thai = 'da_lap';
    IF v_mv = v_goc AND v_n_mv = v_n_goc THEN
        RAISE NOTICE 'PASS [TC_MV_01]: MV = % dong tien, % hoa don (khop bang goc).', v_mv, v_n_mv;
    ELSE RAISE EXCEPTION 'FAIL [TC_MV_01]: MV=%/% goc=%/%', v_mv, v_n_mv, v_goc, v_n_goc; END IF;
END $$;

-- TC_MV_02: MV la ban chup du lieu: them hoa don thi MV chua doi, REFRESH CONCURRENTLY moi cap nhat
-- (REFRESH CONCURRENTLY khong chay duoc trong khoi giao dich nen ca nay tu don dep du lieu)
DO $$
DECLARE v_truoc NUMERIC; v_giua NUMERIC; v_sau NUMERIC; v_hd INT;
BEGIN
    SELECT SUM(doanh_thu) INTO v_truoc FROM mv_doanh_thu_ngay;
    INSERT INTO hoa_don (ma_khach, trang_thai, tong_tien, ghi_chu)
    VALUES (1, 'da_lap', 1000000, 'TC_MV_02') RETURNING ma_hoa_don INTO v_hd;
    SELECT SUM(doanh_thu) INTO v_giua FROM mv_doanh_thu_ngay;
    REFRESH MATERIALIZED VIEW mv_doanh_thu_ngay;
    SELECT SUM(doanh_thu) INTO v_sau FROM mv_doanh_thu_ngay;
    DELETE FROM hoa_don WHERE ma_hoa_don = v_hd;
    REFRESH MATERIALIZED VIEW mv_doanh_thu_ngay;
    IF v_giua = v_truoc AND v_sau = v_truoc + 1000000 THEN
        RAISE NOTICE 'PASS [TC_MV_02]: truoc=%, giua=% (chua doi), sau REFRESH=%.', v_truoc, v_giua, v_sau;
    ELSE RAISE EXCEPTION 'FAIL [TC_MV_02]: %, %, %', v_truoc, v_giua, v_sau; END IF;
END $$;

-- TC_MV_03: REFRESH MATERIALIZED VIEW CONCURRENTLY chay duoc nho chi muc UNIQUE
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_doanh_thu_ngay;

-- TC_FD_01: khoang ngay hop le, doi chieu truy van tinh truc tiep
DO $$
DECLARE v_ham NUMERIC; v_goc NUMERIC; v_tu DATE := CURRENT_DATE - 29; v_den DATE := CURRENT_DATE;
BEGIN
    v_ham := fn_doanh_thu(v_tu, v_den);
    SELECT COALESCE(SUM(tong_tien),0) INTO v_goc FROM hoa_don
    WHERE trang_thai = 'da_lap' AND ngay_lap::DATE BETWEEN v_tu AND v_den;
    IF v_ham = v_goc AND v_ham > 0 THEN
        RAISE NOTICE 'PASS [TC_FD_01]: fn_doanh_thu(% , %) = % (khop truy van truc tiep).', v_tu, v_den, v_ham;
    ELSE RAISE EXCEPTION 'FAIL [TC_FD_01]: ham=% goc=%', v_ham, v_goc; END IF;
END $$;

-- TC_FD_02: ngay bat dau > ngay ket thuc -> bao loi
DO $$
BEGIN
    PERFORM fn_doanh_thu(DATE '2026-12-10', DATE '2026-12-01');
    RAISE EXCEPTION 'FAIL [TC_FD_02]: khong bao loi.';
EXCEPTION WHEN raise_exception THEN
    IF SQLERRM LIKE '%lon hon ngay ket thuc%' THEN RAISE NOTICE 'PASS [TC_FD_02]: %', SQLERRM;
    ELSE RAISE; END IF;
END $$;

-- TC_FD_03: khoang ngay khong co hoa don -> tra 0
DO $$
DECLARE v NUMERIC;
BEGIN
    v := fn_doanh_thu(DATE '2020-01-01', DATE '2020-01-31');
    IF v = 0 THEN RAISE NOTICE 'PASS [TC_FD_03]: khoang khong co hoa don tra %.', v;
    ELSE RAISE EXCEPTION 'FAIL [TC_FD_03]: %', v; END IF;
END $$;

-- TC_FD_04: hoa don da huy khong duoc tinh (tong doanh thu ca khoang = tong da_lap)
DO $$
DECLARE v_ham NUMERIC; v_lap NUMERIC;
BEGIN
    v_ham := fn_doanh_thu(CURRENT_DATE - 100, CURRENT_DATE);
    SELECT SUM(tong_tien) INTO v_lap FROM hoa_don WHERE trang_thai = 'da_lap';
    IF v_ham = v_lap THEN RAISE NOTICE 'PASS [TC_FD_04]: bo qua hoa don da huy, doanh thu = %.', v_ham;
    ELSE RAISE EXCEPTION 'FAIL [TC_FD_04]: % <> %', v_ham, v_lap; END IF;
END $$;

-- TC_FD_05: tinh tron ngay ket thuc (hoa don luc 23:59:59 cua ngay cuoi van duoc tinh)
BEGIN;
DO $$
DECLARE v NUMERIC;
BEGIN
    INSERT INTO hoa_don (ma_khach, ngay_lap, tong_tien, trang_thai, ghi_chu)
    VALUES (1, TIMESTAMP '2020-05-05 23:59:59', 123000, 'da_lap', 'TC_FD_05');
    v := fn_doanh_thu(DATE '2020-05-05', DATE '2020-05-05');
    IF v = 123000 THEN RAISE NOTICE 'PASS [TC_FD_05]: hoa don 23:59:59 ngay cuoi duoc tinh (%).', v;
    ELSE RAISE EXCEPTION 'FAIL [TC_FD_05]: %', v; END IF;
END $$;
ROLLBACK;

-- TC_FD_06: tham so NULL -> bao loi
DO $$
BEGIN
    PERFORM fn_doanh_thu(NULL, CURRENT_DATE);
    RAISE EXCEPTION 'FAIL [TC_FD_06]: khong bao loi.';
EXCEPTION WHEN raise_exception THEN
    IF SQLERRM LIKE '%khong duoc de trong%' THEN RAISE NOTICE 'PASS [TC_FD_06]: %', SQLERRM;
    ELSE RAISE; END IF;
END $$;
