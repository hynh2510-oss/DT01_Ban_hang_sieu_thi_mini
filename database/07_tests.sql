-- ============================================================================
-- De tai DT01: Xay dung co so du lieu ban hang sieu thi mini
-- File: 07_tests.sql
-- Phan cua Tram (cac thanh vien khac tu bo sung ca kiem thu phan minh)
-- Tac gia: Đoàn Thùy Thảo Trâm
-- Phan hien co: Ca kiem thu cho phan cua Tram (Schema, Data, fn_ton_kho, trg_tru_kho)
-- ============================================================================

SET client_encoding = 'UTF8';

\echo '============================================================================'
\echo 'BAT DAU KIEM THU PHAN CUA TRAM (SCHEMA, DATA, fn_ton_kho, trg_tru_kho)'
\echo '============================================================================'

-- ----------------------------------------------------------------------------
-- PHAN 1: Kiem tra so luong du lieu mau va doi soat ton kho (02_data.sql)
-- ----------------------------------------------------------------------------
\echo '[1] Thong ke so dong tung bang sau khi nap du lieu mau:'
SELECT 'danh_muc' AS ten_bang, COUNT(*) AS so_dong FROM danh_muc
UNION ALL
SELECT 'hang_hoa', COUNT(*) FROM hang_hoa
UNION ALL
SELECT 'khach_hang', COUNT(*) FROM khach_hang
UNION ALL
SELECT 'hoa_don', COUNT(*) FROM hoa_don
UNION ALL
SELECT 'chi_tiet_hoa_don', COUNT(*) FROM chi_tiet_hoa_don
UNION ALL
SELECT 'phieu_nhap_kho', COUNT(*) FROM phieu_nhap_kho
ORDER BY ten_bang;

\echo '[2] Kiem tra ton kho cua 3 mat hang mau (ma_hang 1, 2, 3 phai bang 100):'
SELECT ma_hang, ten_hang, ton_kho
FROM hang_hoa
WHERE ma_hang IN (1, 2, 3)
ORDER BY ma_hang;

\echo '[3] Doi soat ton kho voi tong nhap - tong ban (da_lap): so dong lech phai bang 0:'
SELECT COUNT(*) AS so_mat_hang_lech_ton
FROM (
    SELECT
        hh.ma_hang,
        hh.ton_kho,
        COALESCE((SELECT SUM(pn.so_luong) FROM phieu_nhap_kho pn WHERE pn.ma_hang = hh.ma_hang), 0)
        - COALESCE((
            SELECT SUM(ct.so_luong)
            FROM chi_tiet_hoa_don ct
            JOIN hoa_don hd ON hd.ma_hoa_don = ct.ma_hoa_don
            WHERE ct.ma_hang = hh.ma_hang AND hd.trang_thai = 'da_lap'
        ), 0) AS ton_tinh_toan
    FROM hang_hoa hh
) t
WHERE t.ton_kho <> t.ton_tinh_toan;

-- ----------------------------------------------------------------------------
-- PHAN 2: Kiem thu ham fn_ton_kho (Tram)
-- ----------------------------------------------------------------------------
\echo '[4] Kiem thu ham fn_ton_kho:'

-- TC_FN_01 (Hop le): Tra cuu ma hang 1 (ton_kho = 100)
DO $$
DECLARE
    v_kq INT;
BEGIN
    v_kq := fn_ton_kho(1);
    IF v_kq = 100 THEN
        RAISE NOTICE 'PASS [TC_FN_01]: fn_ton_kho(1) tra ve % (khop mong doi = 100).', v_kq;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_FN_01]: Mong doi 100 nhung nhan duoc %.', v_kq;
    END IF;
END $$;

-- TC_FN_02 (Hop le - hang ton thap): Tra cuu ma hang 34 (ton_kho = 5)
DO $$
DECLARE
    v_kq INT;
BEGIN
    v_kq := fn_ton_kho(34);
    IF v_kq = 5 THEN
        RAISE NOTICE 'PASS [TC_FN_02]: fn_ton_kho(34) tra ve % (khop mong doi = 5).', v_kq;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_FN_02]: Mong doi 5 nhung nhan duoc %.', v_kq;
    END IF;
END $$;

-- TC_FN_03 (Khong ton tai): Tra cuu ma hang 999999 -> mong doi NULL
DO $$
DECLARE
    v_kq INT;
BEGIN
    v_kq := fn_ton_kho(999999);
    IF v_kq IS NULL THEN
        RAISE NOTICE 'PASS [TC_FN_03]: fn_ton_kho(999999) tra ve NULL dung mong doi.';
    ELSE
        RAISE EXCEPTION 'FAIL [TC_FN_03]: Mong doi NULL nhung nhan duoc %.', v_kq;
    END IF;
END $$;

-- TC_FN_04 (Tham so NULL): fn_ton_kho(NULL) -> mong doi NULL
DO $$
DECLARE
    v_kq INT;
BEGIN
    v_kq := fn_ton_kho(NULL);
    IF v_kq IS NULL THEN
        RAISE NOTICE 'PASS [TC_FN_04]: fn_ton_kho(NULL) tra ve NULL dung mong doi.';
    ELSE
        RAISE EXCEPTION 'FAIL [TC_FN_04]: Mong doi NULL nhung nhan duoc %.', v_kq;
    END IF;
END $$;

-- Hien thi bang ket qua truy van fn_ton_kho minh hoa
SELECT
    ma_hang,
    fn_ton_kho(ma_hang) AS ton_kho_tu_ham
FROM (VALUES (1), (2), (3), (34), (999999)) AS t(ma_hang);

-- ----------------------------------------------------------------------------
-- PHAN 3: Kiem thu trigger trg_tru_kho (Tram)
-- Luu y: Dung giao dich thu nghiem va ROLLBACK o cuoi ca hop le de giu nguyen
--        du lieu mau sach cho ca nhom (ma_hang 1, 2, 3 van giu ton_kho = 100).
-- ----------------------------------------------------------------------------
\echo '[5] Kiem thu trigger trg_tru_kho:'

-- TC_TRG_01 (Hop le): Them chi tiet hop le -> ton kho giam dung bang so luong ban
BEGIN;
DO $$
DECLARE
    v_ma_hd      INT;
    v_ton_truoc  INT;
    v_ton_sau    INT;
    v_don_gia    NUMERIC(12, 2);
BEGIN
    SELECT ton_kho, don_gia INTO v_ton_truoc, v_don_gia FROM hang_hoa WHERE ma_hang = 4;

    INSERT INTO hoa_don (ma_khach, trang_thai, ghi_chu)
    VALUES (1, 'da_lap', 'Test trg_tru_kho hop le')
    RETURNING ma_hoa_don INTO v_ma_hd;

    INSERT INTO chi_tiet_hoa_don (ma_hoa_don, ma_hang, so_luong, don_gia_ban)
    VALUES (v_ma_hd, 4, 3, v_don_gia);

    v_ton_sau := fn_ton_kho(4);

    IF v_ton_sau = v_ton_truoc - 3 THEN
        RAISE NOTICE 'PASS [TC_TRG_01]: Them chi tiet so luong 3 cho ma_hang 4 -> ton giam tu % xuong %.',
            v_ton_truoc, v_ton_sau;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_TRG_01]: Ton kho sai! Truoc=%, Sau=%.', v_ton_truoc, v_ton_sau;
    END IF;
END $$;
ROLLBACK;

-- TC_TRG_02 (Vi pham - Vuot ton kho): Them chi tiet so luong lon hon ton kho -> bi chan
-- Dung co v_bi_chan va kiem tra thong diep loi cua trigger, de loi RAISE 'FAIL...'
-- do chinh test nem ra khong bi nham thanh PASS.
BEGIN;
DO $$
DECLARE
    v_ma_hd      INT;
    v_ton_truoc  INT;
    v_ton_sau    INT;
    v_don_gia    NUMERIC(12, 2);
    v_bi_chan    BOOLEAN := FALSE;
BEGIN
    SELECT ton_kho, don_gia INTO v_ton_truoc, v_don_gia FROM hang_hoa WHERE ma_hang = 34;

    INSERT INTO hoa_don (ma_khach, trang_thai, ghi_chu)
    VALUES (1, 'da_lap', 'Test trg_tru_kho vuot ton')
    RETURNING ma_hoa_don INTO v_ma_hd;

    BEGIN
        -- Co tinh ban vuot ton kho (ton hien tai = 5, yeu cau 999)
        INSERT INTO chi_tiet_hoa_don (ma_hoa_don, ma_hang, so_luong, don_gia_ban)
        VALUES (v_ma_hd, 34, 999, v_don_gia);
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM LIKE '%khong du ton kho%' THEN
                v_bi_chan := TRUE;
                RAISE NOTICE 'Trigger bao loi dung mong doi: %', SQLERRM;
            ELSE
                RAISE EXCEPTION 'FAIL [TC_TRG_02]: Loi khong dung mong doi: %', SQLERRM;
            END IF;
    END;

    IF NOT v_bi_chan THEN
        RAISE EXCEPTION 'FAIL [TC_TRG_02]: Khong chan duoc thao tac ban vuot ton kho!';
    END IF;

    v_ton_sau := fn_ton_kho(34);
    IF v_ton_sau = v_ton_truoc THEN
        RAISE NOTICE 'PASS [TC_TRG_02]: Da chan giao dich vuot ton kho. Ton van giu nguyen = %.', v_ton_sau;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_TRG_02]: Ton kho bi thay doi ngoai y muon (truoc=%, sau=%)!', v_ton_truoc, v_ton_sau;
    END IF;
END $$;
ROLLBACK;

-- TC_TRG_03 (Vi pham - Hoa don da huy): Them chi tiet vao hoa don trang_thai = 'da_huy' -> bi chan
DO $$
DECLARE
    v_ma_hd_huy  INT;
    v_ton_truoc  INT;
    v_ton_sau    INT;
    v_don_gia    NUMERIC(12, 2);
    v_bi_chan    BOOLEAN := FALSE;
BEGIN
    SELECT ma_hoa_don INTO v_ma_hd_huy FROM hoa_don WHERE trang_thai = 'da_huy' LIMIT 1;
    IF v_ma_hd_huy IS NULL THEN
        RAISE EXCEPTION 'FAIL [TC_TRG_03]: Khong co hoa don da_huy nao trong du lieu mau.';
    END IF;
    SELECT ton_kho, don_gia INTO v_ton_truoc, v_don_gia FROM hang_hoa WHERE ma_hang = 40;

    BEGIN
        INSERT INTO chi_tiet_hoa_don (ma_hoa_don, ma_hang, so_luong, don_gia_ban)
        VALUES (v_ma_hd_huy, 40, 1, v_don_gia);
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM LIKE '%da bi huy%' THEN
                v_bi_chan := TRUE;
                RAISE NOTICE 'Trigger bao loi dung mong doi: %', SQLERRM;
            ELSE
                RAISE EXCEPTION 'FAIL [TC_TRG_03]: Loi khong dung mong doi: %', SQLERRM;
            END IF;
    END;

    IF NOT v_bi_chan THEN
        RAISE EXCEPTION 'FAIL [TC_TRG_03]: Khong chan duoc them chi tiet vao hoa don da huy!';
    END IF;

    v_ton_sau := fn_ton_kho(40);
    IF v_ton_sau = v_ton_truoc THEN
        RAISE NOTICE 'PASS [TC_TRG_03]: Da chan them chi tiet vao hoa don da huy. Ton van = %.', v_ton_sau;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_TRG_03]: Ton kho bi thay doi (truoc=%, sau=%)!', v_ton_truoc, v_ton_sau;
    END IF;
END $$;

-- ----------------------------------------------------------------------------
-- PHAN 4: Kiem thu bo sung rang buoc CHECK cua luoc do (01_schema.sql)
-- ----------------------------------------------------------------------------
\echo '[6] Kiem thu rang buoc CHECK trong 01_schema.sql:'

-- TC_CHK_01 (Vi pham): Don gia <= 0 bi chan boi CHECK
DO $$
BEGIN
    INSERT INTO hang_hoa (ten_hang, ma_danh_muc, don_vi_tinh, don_gia, ton_kho)
    VALUES ('Hang test gia am', 1, 'Cái', -5000, 10);
    RAISE EXCEPTION 'FAIL [TC_CHK_01]: Khong chan duoc don_gia <= 0!';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'PASS [TC_CHK_01]: CHECK chan thanh cong don_gia <= 0 (%).', SQLERRM;
END $$;

-- TC_CHK_02 (Vi pham): Trang thai hoa don khong hop le bi chan boi CHECK
DO $$
BEGIN
    INSERT INTO hoa_don (ma_khach, trang_thai)
    VALUES (1, 'cho_duyet');
    RAISE EXCEPTION 'FAIL [TC_CHK_02]: Khong chan duoc trang_thai khong hop le!';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'PASS [TC_CHK_02]: CHECK chan thanh cong trang_thai sai (%).', SQLERRM;
END $$;

\echo '============================================================================'
\echo 'HOAN TAT KIEM THU PHAN CUA TRAM'
\echo '============================================================================'

-- Tac gia: Phan Thi Thanh Huyen
-- TC_HH_01: tim "coca" co ket qua
DO $$
DECLARE v_so INT;
BEGIN
    SELECT COUNT(*) INTO v_so FROM fn_tra_cuu_hang_hoa('coca');
    IF v_so >= 1 THEN
        RAISE NOTICE 'PASS [TC_HH_01]: tim "coca" ra % dong.', v_so;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_HH_01]: khong tim thay hang "coca".';
    END IF;
END $$;

-- TC_HH_02: tu khoa khong co -> 0 dong
DO $$
DECLARE v_so INT;
BEGIN
    SELECT COUNT(*) INTO v_so FROM fn_tra_cuu_hang_hoa('zzzzkhongco');
    IF v_so = 0 THEN
        RAISE NOTICE 'PASS [TC_HH_02]: tu khoa khong khop tra ve 0 dong.';
    ELSE
        RAISE EXCEPTION 'FAIL [TC_HH_02]: mong doi 0, nhan duoc %.', v_so;
    END IF;
END $$;

-- TC_TT_01: fn_thanh_tien(3, 10000) = 30000
DO $$
DECLARE v_kq NUMERIC;
BEGIN
    v_kq := fn_thanh_tien(3, 10000);
    IF v_kq = 30000 THEN
        RAISE NOTICE 'PASS [TC_TT_01]: fn_thanh_tien(3, 10000) = %.', v_kq;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_TT_01]: mong doi 30000, nhan duoc %.', v_kq;
    END IF;
END $$;

-- TC_TT_02: so luong NULL -> NULL
DO $$
DECLARE v_kq NUMERIC;
BEGIN
    v_kq := fn_thanh_tien(NULL, 10000);
    IF v_kq IS NULL THEN
        RAISE NOTICE 'PASS [TC_TT_02]: so luong NULL tra ve NULL.';
    ELSE
        RAISE EXCEPTION 'FAIL [TC_TT_02]: mong doi NULL, nhan duoc %.', v_kq;
    END IF;
END $$;

-- TC_Q4_01: cac hang 34..37 deu co trong Q4
DO $$
DECLARE v_so INT;
BEGIN
    SELECT COUNT(*) INTO v_so FROM hang_hoa
    WHERE ton_kho < (SELECT AVG(ton_kho) FROM hang_hoa) AND ma_hang IN (34, 35, 36, 37);
    IF v_so = 4 THEN
        RAISE NOTICE 'PASS [TC_Q4_01]: ca 4 hang ton thap deu xuat hien.';
    ELSE
        RAISE EXCEPTION 'FAIL [TC_Q4_01]: mong doi 4, nhan duoc %.', v_so;
    END IF;
END $$;

-- TC_VIEW_01: tong thanh_tien trong view khop tong_tien hoa don da_lap
DO $$
DECLARE v_view NUMERIC; v_bang NUMERIC;
BEGIN
    SELECT COALESCE(SUM(thanh_tien), 0) INTO v_view FROM v_hoa_don_chi_tiet WHERE trang_thai = 'da_lap';
    SELECT COALESCE(SUM(tong_tien), 0) INTO v_bang FROM hoa_don WHERE trang_thai = 'da_lap';
    IF v_view = v_bang THEN
        RAISE NOTICE 'PASS [TC_VIEW_01]: view khop hoa_don, tong = %.', v_view;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_VIEW_01]: view = %, hoa_don = %.', v_view, v_bang;
    END IF;
END $$;

-- TC_Q4_02 (khong hop le): hang ton cao (ma 1, ton 100) khong duoc co trong Q4
DO $$
DECLARE v_so INT;
BEGIN
    SELECT COUNT(*) INTO v_so FROM hang_hoa
    WHERE ton_kho < (SELECT AVG(ton_kho) FROM hang_hoa) AND ma_hang = 1;
    IF v_so = 0 THEN
        RAISE NOTICE 'PASS [TC_Q4_02]: hang ton cao khong xuat hien trong Q4.';
    ELSE
        RAISE EXCEPTION 'FAIL [TC_Q4_02]: hang 1 khong duoc co trong Q4.';
    END IF;
END $$;

-- TC_Q5_01 (hop le): Q5 tra ve tu 1 den 5 dong
DO $$
DECLARE v_so INT;
BEGIN
    SELECT COUNT(*) INTO v_so FROM (
        WITH ban_30_ngay AS (
            SELECT ct.ma_hang, SUM(ct.so_luong) AS tong_sl
            FROM chi_tiet_hoa_don ct
            JOIN hoa_don hd ON hd.ma_hoa_don = ct.ma_hoa_don
            WHERE hd.trang_thai = 'da_lap'
              AND hd.ngay_lap >= LOCALTIMESTAMP - INTERVAL '30 days'
            GROUP BY ct.ma_hang
        )
        SELECT 1 FROM ban_30_ngay ORDER BY tong_sl DESC LIMIT 5
    ) t;
    IF v_so BETWEEN 1 AND 5 THEN
        RAISE NOTICE 'PASS [TC_Q5_01]: Q5 tra ve % dong.', v_so;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_Q5_01]: so dong = %.', v_so;
    END IF;
END $$;

-- TC_Q5_02 (khong hop le): doi het hoa don ve qua khu 1 nam -> Q5 rong
BEGIN;
UPDATE hoa_don SET ngay_lap = ngay_lap - INTERVAL '1 year';
DO $$
DECLARE v_so INT;
BEGIN
    SELECT COUNT(*) INTO v_so FROM (
        WITH ban_30_ngay AS (
            SELECT ct.ma_hang, SUM(ct.so_luong) AS tong_sl
            FROM chi_tiet_hoa_don ct
            JOIN hoa_don hd ON hd.ma_hoa_don = ct.ma_hoa_don
            WHERE hd.trang_thai = 'da_lap'
              AND hd.ngay_lap >= LOCALTIMESTAMP - INTERVAL '30 days'
            GROUP BY ct.ma_hang
        )
        SELECT 1 FROM ban_30_ngay
    ) t;
    IF v_so = 0 THEN
        RAISE NOTICE 'PASS [TC_Q5_02]: khong co hoa don trong 30 ngay thi Q5 rong.';
    ELSE
        RAISE EXCEPTION 'FAIL [TC_Q5_02]: mong doi 0, nhan duoc %.', v_so;
    END IF;
END $$;
ROLLBACK;

-- TC_Q6_01 (hop le): co it nhat 1 khach tren muc trung binh
DO $$
DECLARE v_so INT;
BEGIN
    WITH chi_tieu AS (
        SELECT ma_khach, SUM(tong_tien) AS tong_chi
        FROM hoa_don WHERE trang_thai = 'da_lap' GROUP BY ma_khach
    )
    SELECT COUNT(*) INTO v_so FROM chi_tieu
    WHERE tong_chi > (SELECT AVG(tong_chi) FROM chi_tieu);
    IF v_so >= 1 THEN
        RAISE NOTICE 'PASS [TC_Q6_01]: co % khach tren muc trung binh.', v_so;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_Q6_01]: khong co khach nao tren trung binh.';
    END IF;
END $$;

-- TC_Q6_02 (khong hop le): khach 56..60 chua mua hang khong xuat hien trong Q6
DO $$
DECLARE v_so INT;
BEGIN
    WITH chi_tieu AS (
        SELECT ma_khach, SUM(tong_tien) AS tong_chi
        FROM hoa_don WHERE trang_thai = 'da_lap' GROUP BY ma_khach
    )
    SELECT COUNT(*) INTO v_so FROM chi_tieu
    WHERE tong_chi > (SELECT AVG(tong_chi) FROM chi_tieu)
      AND ma_khach BETWEEN 56 AND 60;
    IF v_so = 0 THEN
        RAISE NOTICE 'PASS [TC_Q6_02]: khach chua mua hang khong xuat hien trong Q6.';
    ELSE
        RAISE EXCEPTION 'FAIL [TC_Q6_02]: co % khach chua mua hang trong Q6.', v_so;
    END IF;
END $$;

-- TC_VIEW_02 (khong hop le): view khong duoc lam mat dong chi tiet nao
DO $$
DECLARE v_view INT; v_bang INT;
BEGIN
    SELECT COUNT(*) INTO v_view FROM v_hoa_don_chi_tiet;
    SELECT COUNT(*) INTO v_bang FROM chi_tiet_hoa_don;
    IF v_view = v_bang THEN
        RAISE NOTICE 'PASS [TC_VIEW_02]: view co du % dong.', v_view;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_VIEW_02]: view = %, chi tiet = %.', v_view, v_bang;
    END IF;
END $$;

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

\echo ============================================================================
\echo BAT DAU KIEM THU PHAN CUA LUY
\echo ============================================================================

\echo [1] Kiem thu thu tuc sp_nhap_kho

-- NK01: Nhap kho hop le
BEGIN;

DO $$
DECLARE
    v_ton_cu INT;
    v_ton_moi INT;
    v_ton_thuc_te INT;
    v_phieu_cu BIGINT;
    v_phieu_moi BIGINT;
BEGIN
    -- Arrange
    SELECT ton_kho INTO STRICT v_ton_cu
    FROM hang_hoa
    WHERE ma_hang = 1;

    SELECT COUNT(*) INTO v_phieu_cu
    FROM phieu_nhap_kho;

    -- Act
    CALL sp_nhap_kho(1, 20, v_ton_moi);

    -- Assert
    SELECT ton_kho INTO v_ton_thuc_te
    FROM hang_hoa
    WHERE ma_hang = 1;

    SELECT COUNT(*) INTO v_phieu_moi
    FROM phieu_nhap_kho;

    IF v_ton_moi IS DISTINCT FROM v_ton_cu + 20
       OR v_ton_thuc_te IS DISTINCT FROM v_ton_cu + 20
       OR v_phieu_moi <> v_phieu_cu + 1 THEN
        RAISE EXCEPTION 'FAIL [NK01]';
    END IF;

    RAISE NOTICE
        'PASS [NK01]: Ton kho tang tu % len %, tao them 1 phieu nhap.',
        v_ton_cu, v_ton_moi;
END;
$$;

ROLLBACK;


-- NK02 - NK06: Cac truong hop vi pham
DO $$
DECLARE
    r RECORD;
    v_ton_moi INT;
    v_ton_cu INT;
    v_phieu_cu BIGINT;
    v_bi_chan BOOLEAN;
BEGIN
    SELECT ton_kho INTO STRICT v_ton_cu
    FROM hang_hoa
    WHERE ma_hang = 1;

    SELECT COUNT(*) INTO v_phieu_cu
    FROM phieu_nhap_kho;

    FOR r IN
        SELECT *
        FROM (
            VALUES
            ('NK02', 1, 0, NULL::NUMERIC,
             'So luong nhap phai lon hon 0.'),

            ('NK03', 1, -10, NULL::NUMERIC,
             'So luong nhap phai lon hon 0.'),

            ('NK04', 999999, 20, NULL::NUMERIC,
             'Ma hang 999999 khong ton tai.'),

            ('NK05', 1, NULL::INT, NULL::NUMERIC,
             'So luong nhap phai lon hon 0.'),

            ('NK06', 1, 20, -5000::NUMERIC,
             'Don gia nhap phai lon hon 0.')
        ) AS t(
            ma_test,
            ma_hang,
            so_luong,
            don_gia,
            loi_mong_doi
        )
    LOOP
        v_bi_chan := FALSE;
        v_ton_moi := NULL;

        BEGIN
            CALL sp_nhap_kho(
                r.ma_hang,
                r.so_luong,
                v_ton_moi,
                r.don_gia
            );

        EXCEPTION
            WHEN raise_exception THEN
                IF SQLERRM <> r.loi_mong_doi THEN
                    RAISE;
                END IF;

                v_bi_chan := TRUE;
        END;

        IF NOT v_bi_chan THEN
            RAISE EXCEPTION
                'FAIL [%]: Khong chan du lieu vi pham.',
                r.ma_test;
        END IF;

        IF (SELECT ton_kho FROM hang_hoa
            WHERE ma_hang = 1)
            IS DISTINCT FROM v_ton_cu
           OR (SELECT COUNT(*) FROM phieu_nhap_kho)
            <> v_phieu_cu THEN
            RAISE EXCEPTION
                'FAIL [%]: Du lieu bi thay doi.',
                r.ma_test;
        END IF;

        RAISE NOTICE
            'PASS [%]: %',
            r.ma_test,
            r.loi_mong_doi;
    END LOOP;
END;
$$;


-- NK07: Nhap kho voi day du tham so
BEGIN;

DO $$
DECLARE
    v_ton_cu INT;
    v_ton_moi INT;
    v_phieu_cu BIGINT;
    v_ma_phieu_cu INT;
BEGIN
    -- Arrange
    SELECT ton_kho INTO STRICT v_ton_cu
    FROM hang_hoa
    WHERE ma_hang = 1;

    SELECT COUNT(*), COALESCE(MAX(ma_phieu_nhap), 0)
    INTO v_phieu_cu, v_ma_phieu_cu
    FROM phieu_nhap_kho;

    -- Act
    CALL sp_nhap_kho(
        1,
        15,
        v_ton_moi,
        8000,
        'Kiem thu nhap kho Luy'
    );

    -- Assert
    IF v_ton_moi IS DISTINCT FROM v_ton_cu + 15
       OR (SELECT ton_kho FROM hang_hoa
           WHERE ma_hang = 1)
          IS DISTINCT FROM v_ton_cu + 15
       OR (SELECT COUNT(*) FROM phieu_nhap_kho)
          <> v_phieu_cu + 1
       OR NOT EXISTS (
           SELECT 1
           FROM phieu_nhap_kho
           WHERE ma_phieu_nhap > v_ma_phieu_cu
             AND ma_hang = 1
             AND so_luong = 15
             AND don_gia_nhap = 8000
             AND ghi_chu = 'Kiem thu nhap kho Luy'
       ) THEN
        RAISE EXCEPTION 'FAIL [NK07]';
    END IF;

    RAISE NOTICE
        'PASS [NK07]: Ton moi = %, thong tin phieu nhap chinh xac.',
        v_ton_moi;
END;
$$;

ROLLBACK;


-- NK08: Kiem tra tinh nguyen tu khi tran so nguyen
DO $$
DECLARE
    v_ton_cu INT;
    v_ton_moi INT;
    v_phieu_cu BIGINT;
    v_bi_chan BOOLEAN := FALSE;
BEGIN
    -- Arrange
    SELECT ton_kho INTO STRICT v_ton_cu
    FROM hang_hoa
    WHERE ma_hang = 1;

    SELECT COUNT(*) INTO v_phieu_cu
    FROM phieu_nhap_kho;

    IF v_ton_cu <= 0 THEN
        RAISE EXCEPTION
            'FAIL [NK08]: Du lieu nen khong phu hop.';
    END IF;

    -- Act
    BEGIN
        CALL sp_nhap_kho(
            1,
            2147483647,
            v_ton_moi
        );

    EXCEPTION
        WHEN numeric_value_out_of_range THEN
            v_bi_chan := TRUE;
    END;

    -- Assert
    IF NOT v_bi_chan
       OR (SELECT ton_kho FROM hang_hoa
           WHERE ma_hang = 1)
          IS DISTINCT FROM v_ton_cu
       OR (SELECT COUNT(*) FROM phieu_nhap_kho)
          <> v_phieu_cu THEN
        RAISE EXCEPTION 'FAIL [NK08]';
    END IF;

    RAISE NOTICE
        'PASS [NK08]: Loi tran so, phieu nhap va ton kho duoc hoan tac.';
END;
$$;

\echo HOAN TAT KIEM THU THU TUC NHAP KHO CUA LUY
-- ============================================================================
-- KIEM THU TRIGGER KIEM SOAT HANG HOA
-- Tac gia: Thới Đình Thị Thanh Lũy
-- ============================================================================

\echo [2] Kiem thu trigger trg_kiem_soat_hang_hoa

-- HH01: Cap nhat hang hoa hop le
BEGIN;

DO $$
DECLARE
    v_gia_moi NUMERIC;
BEGIN
    -- Arrange
    PERFORM 1
    FROM hang_hoa
    WHERE ma_hang = 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'FAIL [HH01]: Khong tim thay mat hang.';
    END IF;

    -- Act
    UPDATE hang_hoa
    SET don_gia = 15000
    WHERE ma_hang = 1;

    -- Assert
    SELECT don_gia INTO STRICT v_gia_moi
    FROM hang_hoa
    WHERE ma_hang = 1;

    IF v_gia_moi IS DISTINCT FROM 15000 THEN
        RAISE EXCEPTION 'FAIL [HH01]';
    END IF;

    RAISE NOTICE
        'PASS [HH01]: Cap nhat don gia hop le = %.',
        v_gia_moi;
END;
$$;

ROLLBACK;
-- HH02 - HH05: Cap nhat du lieu vi pham
DO $$
DECLARE
    r RECORD;
    v_hang_cu hang_hoa%ROWTYPE;
    v_hang_moi hang_hoa%ROWTYPE;
    v_bi_chan BOOLEAN;
BEGIN
    -- Arrange
    SELECT * INTO STRICT v_hang_cu
    FROM hang_hoa
    WHERE ma_hang = 1;

    FOR r IN
        SELECT *
        FROM (
            VALUES
            (
                'HH02',
                'UPDATE hang_hoa SET don_gia = 0 WHERE ma_hang = 1',
                'Don gia hang hoa phai lon hon 0.'
            ),
            (
                'HH03',
                'UPDATE hang_hoa SET ton_kho = -10 WHERE ma_hang = 1',
                'So luong ton kho khong duoc am hoac NULL.'
            ),
            (
                'HH04',
                'UPDATE hang_hoa SET ten_hang = ''   '' WHERE ma_hang = 1',
                'Ten hang hoa khong duoc de rong.'
            ),
            (
                'HH05',
                'UPDATE hang_hoa SET ma_hang = 999999 WHERE ma_hang = 1',
                'Khong duoc thay doi ma hang hoa.'
            )
        ) AS t(ma_test, cau_lenh, loi_mong_doi)
    LOOP
        v_bi_chan := FALSE;

        -- Act
        BEGIN
            EXECUTE r.cau_lenh;

        EXCEPTION
            WHEN check_violation THEN
                IF SQLERRM <> r.loi_mong_doi THEN
                    RAISE;
                END IF;

                v_bi_chan := TRUE;
        END;

        -- Assert
        IF NOT v_bi_chan THEN
            RAISE EXCEPTION
                'FAIL [%]: Khong chan du lieu vi pham.',
                r.ma_test;
        END IF;

        SELECT * INTO STRICT v_hang_moi
        FROM hang_hoa
        WHERE ma_hang = 1;

        IF v_hang_moi IS DISTINCT FROM v_hang_cu THEN
            RAISE EXCEPTION
                'FAIL [%]: Du lieu bi thay doi.',
                r.ma_test;
        END IF;

        RAISE NOTICE
            'PASS [%]: %',
            r.ma_test,
            r.loi_mong_doi;
    END LOOP;
END;
$$;
-- HH06: Them hang hoa hop le
BEGIN;

DO $$
DECLARE
    v_ma_hang INT;
    v_so_hang_cu BIGINT;
BEGIN
    -- Arrange
    SELECT COUNT(*) INTO v_so_hang_cu
    FROM hang_hoa;

    -- Act
    INSERT INTO hang_hoa (
        ten_hang,
        ma_danh_muc,
        don_gia,
        ton_kho
    )
    VALUES (
        'San pham kiem thu Luy',
        1,
        10000,
        0
    )
    RETURNING ma_hang INTO v_ma_hang;

    -- Assert
    IF NOT EXISTS (
        SELECT 1
        FROM hang_hoa
        WHERE ma_hang = v_ma_hang
          AND ten_hang = 'San pham kiem thu Luy'
          AND don_gia = 10000
          AND ton_kho = 0
    )
    OR (SELECT COUNT(*) FROM hang_hoa)
       <> v_so_hang_cu + 1 THEN
        RAISE EXCEPTION 'FAIL [HH06]';
    END IF;

    RAISE NOTICE
        'PASS [HH06]: Them hang hoa hop le, ma hang = %.',
        v_ma_hang;
END;
$$;

ROLLBACK;
-- HH07: Them hang hoa co ten rong
DO $$
DECLARE
    v_so_hang_cu BIGINT;
    v_bi_chan BOOLEAN := FALSE;
BEGIN
    -- Arrange
    SELECT COUNT(*) INTO v_so_hang_cu
    FROM hang_hoa;

    -- Act
    BEGIN
        INSERT INTO hang_hoa (
            ten_hang,
            ma_danh_muc,
            don_gia,
            ton_kho
        )
        VALUES (
            '   ',
            1,
            10000,
            0
        );

    EXCEPTION
        WHEN check_violation THEN
            IF SQLERRM <>
                'Ten hang hoa khong duoc de rong.' THEN
                RAISE;
            END IF;

            v_bi_chan := TRUE;
    END;

    -- Assert
    IF NOT v_bi_chan
       OR (SELECT COUNT(*) FROM hang_hoa)
          <> v_so_hang_cu THEN
        RAISE EXCEPTION 'FAIL [HH07]';
    END IF;

    RAISE NOTICE
        'PASS [HH07]: Chan them hang hoa co ten rong.';
END;
$$;
-- HH08: Them hang hoa co don gia am
DO $$
DECLARE
    v_so_hang_cu BIGINT;
    v_bi_chan BOOLEAN := FALSE;
BEGIN
    -- Arrange
    SELECT COUNT(*) INTO v_so_hang_cu
    FROM hang_hoa;

    -- Act
    BEGIN
        INSERT INTO hang_hoa (
            ten_hang,
            ma_danh_muc,
            don_gia,
            ton_kho
        )
        VALUES (
            'San pham loi don gia Luy',
            1,
            -5000,
            0
        );

    EXCEPTION
        WHEN check_violation THEN
            IF SQLERRM <>
                'Don gia hang hoa phai lon hon 0.' THEN
                RAISE;
            END IF;

            v_bi_chan := TRUE;
    END;

    -- Assert
    IF NOT v_bi_chan
       OR (SELECT COUNT(*) FROM hang_hoa)
          <> v_so_hang_cu THEN
        RAISE EXCEPTION 'FAIL [HH08]';
    END IF;

    RAISE NOTICE
        'PASS [HH08]: Chan them hang hoa co don gia am.';
END;
$$;
\echo [3] Kiem tra du lieu sau khi kiem thu

SELECT ma_hang, ten_hang, don_gia, ton_kho
FROM hang_hoa
WHERE ma_hang = 1;

SELECT COUNT(*) AS so_hang_hoa
FROM hang_hoa;

SELECT COUNT(*) AS so_phieu_nhap
FROM phieu_nhap_kho;

\echo ============================================================================
\echo HOAN TAT KIEM THU PHAN CUA LUY
\echo ============================================================================

BEGIN;
-- ============================================================================
-- PHAN KIEM THU CUA PHUC: sp_lap_hoa_don va 3 kich ban A / B / C
-- Tac gia: Đồng Ngọc Phúc
-- Du lieu mau tu 02_data.sql: ma_hang 1, 2, 3 deu co ton_kho = 100
-- ============================================================================

-- ============================================================================
-- KICH BAN A: DU HANG (Ban 5 hang 1, 10 hang 2, 20 hang 3)
-- Ky vong: Lap hoa don thanh cong, ton lan luot con 95, 90, 80
-- ============================================================================
SELECT '--- TRUOC KICH BAN A ---' AS buoc;
SELECT ma_hang, ten_hang, ton_kho
FROM hang_hoa
WHERE ma_hang IN (1, 2, 3)
ORDER BY ma_hang;

SELECT COUNT(*) AS so_hoa_don_truoc_A FROM hoa_don;

DO $$
DECLARE
    v_ma_hd INT;
BEGIN
    CALL sp_lap_hoa_don(
        1,
        '[
            {"ma_hang": 1, "so_luong": 5},
            {"ma_hang": 2, "so_luong": 10},
            {"ma_hang": 3, "so_luong": 20}
        ]'::JSONB,
        v_ma_hd
    );
    RAISE NOTICE 'Kich ban A THANH CONG - Ma hoa don vua tao: %', v_ma_hd;
END;
$$;

SELECT '--- SAU KICH BAN A ---' AS buoc;
SELECT ma_hang, ten_hang, ton_kho
FROM hang_hoa
WHERE ma_hang IN (1, 2, 3)
ORDER BY ma_hang;

SELECT ma_hoa_don, ma_khach, tong_tien, trang_thai
FROM hoa_don
ORDER BY ma_hoa_don DESC
LIMIT 1;


-- ============================================================================
-- KICH BAN B: THIEU 1 MAT HANG O CUOI (Ban 5 hang 1, 10 hang 2, 500 hang 3)
-- Ky vong: Bao loi, ROLLBACK toan bo, ton giu nguyen 95, 90, 80, khong them hoa don
-- ============================================================================
SELECT '--- TRUOC KICH BAN B ---' AS buoc;
SELECT ma_hang, ten_hang, ton_kho
FROM hang_hoa
WHERE ma_hang IN (1, 2, 3)
ORDER BY ma_hang;

SELECT COUNT(*) AS so_hoa_don_truoc_B FROM hoa_don;

DO $$
DECLARE
    v_ma_hd INT;
BEGIN
    CALL sp_lap_hoa_don(
        1,
        '[
            {"ma_hang": 1, "so_luong": 5},
            {"ma_hang": 2, "so_luong": 10},
            {"ma_hang": 3, "so_luong": 500}
        ]'::JSONB,
        v_ma_hd
    );
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Kich ban B DA CHAN & ROLLBACK DUNG - Loi: %', SQLERRM;
END;
$$;

SELECT '--- SAU KICH BAN B ---' AS buoc;
SELECT ma_hang, ten_hang, ton_kho
FROM hang_hoa
WHERE ma_hang IN (1, 2, 3)
ORDER BY ma_hang;

SELECT COUNT(*) AS so_hoa_don_sau_B FROM hoa_don;


-- ============================================================================
-- KICH BAN C: HUY HOA DON (Huy hoa don vua tao o Kich ban A)
-- Ky vong: Hoa don chuyen 'da_huy', ton kho hoan lai 100, 100, 100
-- (Luu y: Chay duoc sau khi co thu tuc sp_huy_hoa_don cua Sang)
-- ============================================================================
DO $$
DECLARE
    v_ma_hd_can_huy INT;
    v_thong_bao TEXT;
BEGIN
    SELECT ma_hoa_don INTO v_ma_hd_can_huy
    FROM hoa_don
    ORDER BY ma_hoa_don DESC
    LIMIT 1;

    CALL sp_huy_hoa_don(v_ma_hd_can_huy, v_thong_bao);
    RAISE NOTICE 'Kich ban C THANH CONG - %', v_thong_bao;
END;
$$;

SELECT '--- SAU KICH BAN C ---' AS buoc;
SELECT ma_hang, ten_hang, ton_kho
FROM hang_hoa
WHERE ma_hang IN (1, 2, 3)
ORDER BY ma_hang;

SELECT ma_hoa_don, ma_khach, tong_tien, trang_thai
FROM hoa_don
ORDER BY ma_hoa_don DESC
LIMIT 1;


-- ============================================================================
-- KIEM THU BO SUNG (CAC CA LOI)
-- ============================================================================

-- 1. Khach hang khong ton tai
DO $$
DECLARE v_ma_hd INT;
BEGIN
    CALL sp_lap_hoa_don(99999, '[{"ma_hang": 1, "so_luong": 1}]'::JSONB, v_ma_hd);
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Test 1 (KH khong ton tai) DAT - Loi: %', SQLERRM;
END;
$$;

-- 2. Danh sach mat hang rong
DO $$
DECLARE v_ma_hd INT;
BEGIN
    CALL sp_lap_hoa_don(1, '[]'::JSONB, v_ma_hd);
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Test 2 (DS rong) DAT - Loi: %', SQLERRM;
END;
$$;

-- 3. So luong <= 0
DO $$
DECLARE v_ma_hd INT;
BEGIN
    CALL sp_lap_hoa_don(1, '[{"ma_hang": 1, "so_luong": 0}]'::JSONB, v_ma_hd);
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Test 3 (So luong <= 0) DAT - Loi: %', SQLERRM;
END;
$$;

-- 4. Ma hang khong ton tai
DO $$
DECLARE v_ma_hd INT;
BEGIN
    CALL sp_lap_hoa_don(1, '[{"ma_hang": 99999, "so_luong": 1}]'::JSONB, v_ma_hd);
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Test 4 (Ma hang khong ton tai) DAT - Loi: %', SQLERRM;
END;
$$;
ROLLBACK;

-- ============================================================================
-- PHAN 5: Kiem thu phan cua Sang (sp_huy_hoa_don, trg_kiem_soat_chi_tiet)
-- Tac gia: Sang
-- Luu y: Cac ca lam thay doi du lieu duoc boc trong BEGIN ... ROLLBACK de giu
--        nguyen du lieu mau sach cho toan bo nhom.
-- ============================================================================
\echo ''
\echo '============================================================================'
\echo 'BAT DAU KIEM THU PHAN CUA SANG (sp_huy_hoa_don, trg_kiem_soat_chi_tiet)'
\echo '============================================================================'

\echo '[7] Kiem thu thu tuc sp_huy_hoa_don:'

-- TC_HD_HUY_01 (Hop le): Huy hoa don 'da_lap' -> trang thai 'da_huy', hoan kho dung, giu chi tiet
BEGIN;
DO $$
DECLARE
    v_ma_hd         INT := 1;
    v_trang_thai    VARCHAR(20);
    v_so_ct_truoc   INT;
    v_so_ct_sau     INT;
    v_tong_ton_truoc INT;
    v_tong_ton_sau   INT;
    v_tong_ban      INT;
    v_thong_bao     TEXT;
    v_so_lech       INT;
BEGIN
    SELECT COUNT(*), COALESCE(SUM(ct.so_luong), 0), COALESCE(SUM(hh.ton_kho), 0)
      INTO v_so_ct_truoc, v_tong_ban, v_tong_ton_truoc
      FROM chi_tiet_hoa_don ct
      JOIN hang_hoa hh ON hh.ma_hang = ct.ma_hang
     WHERE ct.ma_hoa_don = v_ma_hd;

    CREATE TEMP TABLE tmp_ton_truoc ON COMMIT DROP AS
    SELECT ct.ma_hang, ct.so_luong, hh.ton_kho AS ton_truoc
      FROM chi_tiet_hoa_don ct
      JOIN hang_hoa hh ON hh.ma_hang = ct.ma_hang
     WHERE ct.ma_hoa_don = v_ma_hd;

    CALL sp_huy_hoa_don(v_ma_hd, v_thong_bao);

    SELECT trang_thai INTO v_trang_thai FROM hoa_don WHERE ma_hoa_don = v_ma_hd;

    SELECT COUNT(*), COALESCE(SUM(hh.ton_kho), 0)
      INTO v_so_ct_sau, v_tong_ton_sau
      FROM chi_tiet_hoa_don ct
      JOIN hang_hoa hh ON hh.ma_hang = ct.ma_hang
     WHERE ct.ma_hoa_don = v_ma_hd;

    SELECT COUNT(*)
      INTO v_so_lech
      FROM tmp_ton_truoc t
      JOIN hang_hoa hh ON hh.ma_hang = t.ma_hang
     WHERE hh.ton_kho <> t.ton_truoc + t.so_luong;

    IF v_trang_thai = 'da_huy'
       AND v_so_ct_sau = v_so_ct_truoc
       AND v_so_lech = 0
       AND v_tong_ton_sau = v_tong_ton_truoc + v_tong_ban THEN
        RAISE NOTICE 'PASS [TC_HD_HUY_01]: %. Tong ton truoc=%, hoan=%, sau=% (giu nguyen % dong chi tiet).',
            v_thong_bao, v_tong_ton_truoc, v_tong_ban, v_tong_ton_sau, v_so_ct_sau;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_HD_HUY_01]: trang_thai=%, ct_truoc=%, ct_sau=%, lech=%, ton_truoc=%, ton_sau=%.',
            v_trang_thai, v_so_ct_truoc, v_so_ct_sau, v_so_lech, v_tong_ton_truoc, v_tong_ton_sau;
    END IF;
END $$;
ROLLBACK;

-- TC_HD_HUY_02 (Vi pham): Huy hoa don khong ton tai (ma 999999) -> bao loi
DO $$
DECLARE
    v_thong_bao TEXT;
    v_bi_chan   BOOLEAN := FALSE;
BEGIN
    BEGIN
        CALL sp_huy_hoa_don(999999, v_thong_bao);
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM LIKE '%khong ton tai%' THEN
                v_bi_chan := TRUE;
                RAISE NOTICE 'PASS [TC_HD_HUY_02]: Da chan huy hoa don khong ton tai (%).', SQLERRM;
            ELSE
                RAISE EXCEPTION 'FAIL [TC_HD_HUY_02]: Loi khong dung mong doi: %', SQLERRM;
            END IF;
    END;

    IF NOT v_bi_chan THEN
        RAISE EXCEPTION 'FAIL [TC_HD_HUY_02]: Khong bao loi khi huy hoa don 999999!';
    END IF;
END $$;

-- TC_HD_HUY_03 (Vi pham - Huy trung): Huy hoa don da huy (ma 201 va huy lan 2 sau khi huy) -> bao loi, khong hoan kho lan 2
BEGIN;
DO $$
DECLARE
    v_thong_bao      TEXT;
    v_bi_chan_201    BOOLEAN := FALSE;
    v_bi_chan_lan_2  BOOLEAN := FALSE;
    v_ton_sau_lan_1  INT;
    v_ton_sau_lan_2  INT;
    v_ma_hang_mau    INT;
BEGIN
    -- Truong hop 3a: Hoa don 201 da o trang thai 'da_huy' trong du lieu mau
    BEGIN
        CALL sp_huy_hoa_don(201, v_thong_bao);
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM LIKE '%da duoc huy truoc do%' THEN
                v_bi_chan_201 := TRUE;
            ELSE
                RAISE EXCEPTION 'FAIL [TC_HD_HUY_03a]: Loi khong dung mong doi: %', SQLERRM;
            END IF;
    END;

    -- Truong hop 3b: Huy hoa don 1 thanh cong, sau do huy tiep lan 2
    SELECT ma_hang INTO v_ma_hang_mau FROM chi_tiet_hoa_don WHERE ma_hoa_don = 1 LIMIT 1;
    CALL sp_huy_hoa_don(1, v_thong_bao);
    v_ton_sau_lan_1 := fn_ton_kho(v_ma_hang_mau);

    BEGIN
        CALL sp_huy_hoa_don(1, v_thong_bao);
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM LIKE '%da duoc huy truoc do%' THEN
                v_bi_chan_lan_2 := TRUE;
            ELSE
                RAISE EXCEPTION 'FAIL [TC_HD_HUY_03b]: Loi khong dung mong doi: %', SQLERRM;
            END IF;
    END;

    v_ton_sau_lan_2 := fn_ton_kho(v_ma_hang_mau);

    IF v_bi_chan_201 AND v_bi_chan_lan_2 AND v_ton_sau_lan_2 = v_ton_sau_lan_1 THEN
        RAISE NOTICE 'PASS [TC_HD_HUY_03]: Da chan huy trung ca HD 201 va HD 1 lan 2; ton kho ma_hang % giu nguyen = %.',
            v_ma_hang_mau, v_ton_sau_lan_2;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_HD_HUY_03]: chan_201=%, chan_lan2=%, ton1=%, ton2=%.',
            v_bi_chan_201, v_bi_chan_lan_2, v_ton_sau_lan_1, v_ton_sau_lan_2;
    END IF;
END $$;
ROLLBACK;

-- TC_HD_HUY_04 (Vi pham): Ma hoa don NULL -> bao loi
DO $$
DECLARE
    v_thong_bao TEXT;
    v_bi_chan   BOOLEAN := FALSE;
BEGIN
    BEGIN
        CALL sp_huy_hoa_don(NULL, v_thong_bao);
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM LIKE '%NULL%' THEN
                v_bi_chan := TRUE;
                RAISE NOTICE 'PASS [TC_HD_HUY_04]: Da chan ma hoa don NULL (%).', SQLERRM;
            ELSE
                RAISE EXCEPTION 'FAIL [TC_HD_HUY_04]: Loi khong dung mong doi: %', SQLERRM;
            END IF;
    END;

    IF NOT v_bi_chan THEN
        RAISE EXCEPTION 'FAIL [TC_HD_HUY_04]: Khong bao loi khi ma hoa don NULL!';
    END IF;
END $$;

\echo '[8] Kiem thu trigger trg_kiem_soat_chi_tiet:'

-- TC_CT_01 (Vi pham): Sua (UPDATE) chi tiet cua hoa don da huy (ma 201) -> bi chan
DO $$
DECLARE
    v_ma_hang_201 INT;
    v_sl_truoc    INT;
    v_sl_sau      INT;
    v_bi_chan     BOOLEAN := FALSE;
BEGIN
    SELECT ma_hang, so_luong
      INTO v_ma_hang_201, v_sl_truoc
      FROM chi_tiet_hoa_don
     WHERE ma_hoa_don = 201
     ORDER BY ma_hang
     LIMIT 1;

    BEGIN
        UPDATE chi_tiet_hoa_don
           SET so_luong = so_luong + 5
         WHERE ma_hoa_don = 201
           AND ma_hang = v_ma_hang_201;
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM LIKE '%da bi huy%' THEN
                v_bi_chan := TRUE;
                RAISE NOTICE 'Trigger chan UPDATE dung mong doi: %', SQLERRM;
            ELSE
                RAISE EXCEPTION 'FAIL [TC_CT_01]: Loi khong dung mong doi: %', SQLERRM;
            END IF;
    END;

    SELECT so_luong INTO v_sl_sau
      FROM chi_tiet_hoa_don
     WHERE ma_hoa_don = 201
       AND ma_hang = v_ma_hang_201;

    IF v_bi_chan AND v_sl_sau = v_sl_truoc THEN
        RAISE NOTICE 'PASS [TC_CT_01]: Da chan UPDATE chi tiet hoa don 201 da huy (so_luong giu nguyen = %).', v_sl_sau;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_CT_01]: Khong chan duoc UPDATE hoac so_luong bi doi!';
    END IF;
END $$;

-- TC_CT_02 (Vi pham): Xoa (DELETE) chi tiet cua hoa don da huy (ma 201) -> bi chan
DO $$
DECLARE
    v_so_dong_truoc INT;
    v_so_dong_sau   INT;
    v_bi_chan       BOOLEAN := FALSE;
BEGIN
    SELECT COUNT(*) INTO v_so_dong_truoc FROM chi_tiet_hoa_don WHERE ma_hoa_don = 201;

    BEGIN
        DELETE FROM chi_tiet_hoa_don WHERE ma_hoa_don = 201;
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM LIKE '%da bi huy%' THEN
                v_bi_chan := TRUE;
                RAISE NOTICE 'Trigger chan DELETE dung mong doi: %', SQLERRM;
            ELSE
                RAISE EXCEPTION 'FAIL [TC_CT_02]: Loi khong dung mong doi: %', SQLERRM;
            END IF;
    END;

    SELECT COUNT(*) INTO v_so_dong_sau FROM chi_tiet_hoa_don WHERE ma_hoa_don = 201;

    IF v_bi_chan AND v_so_dong_sau = v_so_dong_truoc THEN
        RAISE NOTICE 'PASS [TC_CT_02]: Da chan DELETE chi tiet hoa don 201 da huy (% dong giu nguyen).', v_so_dong_sau;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_CT_02]: Khong chan duoc DELETE hoac mat du lieu!';
    END IF;
END $$;

-- TC_CT_03 (Hop le): Sua va xoa chi tiet cua hoa don con hieu luc 'da_lap' (ma 2) -> duoc phep
BEGIN;
DO $$
DECLARE
    v_ma_hang_sua INT;
    v_ma_hang_xoa INT;
    v_sl_cu       INT;
    v_sl_moi      INT;
    v_dem_sau     INT;
BEGIN
    SELECT ma_hang, so_luong
      INTO v_ma_hang_sua, v_sl_cu
      FROM chi_tiet_hoa_don
     WHERE ma_hoa_don = 2
     ORDER BY ma_hang
     LIMIT 1;

    SELECT ma_hang
      INTO v_ma_hang_xoa
      FROM chi_tiet_hoa_don
     WHERE ma_hoa_don = 2
       AND ma_hang <> v_ma_hang_sua
     ORDER BY ma_hang
     LIMIT 1;

    UPDATE chi_tiet_hoa_don
       SET so_luong = v_sl_cu + 1
     WHERE ma_hoa_don = 2
       AND ma_hang = v_ma_hang_sua;

    SELECT so_luong INTO v_sl_moi
      FROM chi_tiet_hoa_don
     WHERE ma_hoa_don = 2
       AND ma_hang = v_ma_hang_sua;

    DELETE FROM chi_tiet_hoa_don
     WHERE ma_hoa_don = 2
       AND ma_hang = v_ma_hang_xoa;

    SELECT COUNT(*) INTO v_dem_sau
      FROM chi_tiet_hoa_don
     WHERE ma_hoa_don = 2
       AND ma_hang = v_ma_hang_xoa;

    IF v_sl_moi = v_sl_cu + 1 AND v_dem_sau = 0 THEN
        RAISE NOTICE 'PASS [TC_CT_03]: Cho phep UPDATE (sl % -> %) va DELETE chi tiet cua hoa don da_lap.',
            v_sl_cu, v_sl_moi;
    ELSE
        RAISE EXCEPTION 'FAIL [TC_CT_03]: UPDATE hoac DELETE tren hoa don da_lap khong thanh cong!';
    END IF;
END $$;
ROLLBACK;

\echo '============================================================================'
\echo 'HOAN TAT KIEM THU PHAN CUA SANG'
\echo '============================================================================'

-- Quân | Chỉ bắt đúng lỗi dự kiến. Lỗi khác phải làm dừng kiểm thử.
BEGIN;
DO $$
DECLARE
    id_moi int;
    id_khac int;
    id_cu int;
    sdt text := '0990000123';
BEGIN
    CALL sp_them_khach_hang('  Khách thử  ', sdt, id_moi);
    IF NOT EXISTS (SELECT FROM khach_hang WHERE ma_khach = id_moi
                   AND ho_ten = 'Khách thử' AND so_dien_thoai = sdt) THEN
        RAISE EXCEPTION 'KH01 sai dữ liệu hoặc mã trả về';
    END IF;
    RAISE NOTICE 'PASS KH01 ma_khach=%', id_moi;

    BEGIN
        CALL sp_them_khach_hang('  ', NULL, id_khac);
        RAISE EXCEPTION 'KH02 chấp nhận tên rỗng';
    EXCEPTION WHEN invalid_parameter_value THEN
        RAISE NOTICE 'PASS KH02 %', SQLSTATE;
    END;

    BEGIN
        CALL sp_them_khach_hang('Khách khác', ' ' || sdt, id_khac);
        RAISE EXCEPTION 'KH03 chấp nhận số trùng';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'PASS KH03 %', SQLSTATE;
    END;

    DELETE FROM khach_hang WHERE ma_khach = id_moi;
    IF NOT FOUND THEN RAISE EXCEPTION 'KH04 xóa thất bại'; END IF;
    RAISE NOTICE 'PASS KH04';

    SELECT ma_khach INTO STRICT id_cu FROM hoa_don ORDER BY ma_hoa_don LIMIT 1;
    BEGIN
        DELETE FROM khach_hang WHERE ma_khach = id_cu;
        RAISE EXCEPTION 'KH05 không chặn xóa';
    EXCEPTION WHEN SQLSTATE 'Q0001' THEN
        RAISE NOTICE 'PASS KH05 %', SQLSTATE;
    END;

    CALL sp_them_khach_hang('Thử A', p_ma_khach => id_moi);
    CALL sp_them_khach_hang('Thử B', ' ', id_khac);
    IF (SELECT count(*) FROM khach_hang WHERE ma_khach IN (id_moi, id_khac)
        AND so_dien_thoai IS NULL) <> 2 THEN
        RAISE EXCEPTION 'KH06 sai xử lý số điện thoại trống';
    END IF;
    RAISE NOTICE 'PASS KH06';
END;
$$;
ROLLBACK;
