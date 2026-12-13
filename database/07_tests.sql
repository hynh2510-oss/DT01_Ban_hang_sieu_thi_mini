
-- ============================================================================
-- De tai DT01: Xay dung co so du lieu ban hang sieu thi mini
-- File: 07_tests.sql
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
