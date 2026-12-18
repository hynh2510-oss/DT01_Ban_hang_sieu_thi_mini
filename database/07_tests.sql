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
