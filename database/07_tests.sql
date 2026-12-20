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
