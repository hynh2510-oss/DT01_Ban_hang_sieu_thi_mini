
-- ============================================================================
-- De tai DT01: Xay dung co so du lieu ban hang sieu thi mini
-- File: 04_procedures.sql
-- Phan cua Luy: Thu tuc nhap kho
-- He quan tri CSDL: PostgreSQL 18
-- ============================================================================

SET client_encoding = 'UTF8';

-- ============================================================================
-- Thu tuc: sp_nhap_kho
-- Muc dich: Ghi nhan phieu nhap va cap nhat ton kho.
-- ============================================================================

-- Tac gia: Thới Đình Thị Thanh Lũy
CREATE OR REPLACE PROCEDURE sp_nhap_kho(
    IN p_ma_hang INT,
    IN p_so_luong INT,
    INOUT p_ton_kho_moi INT,
    IN p_don_gia_nhap NUMERIC DEFAULT NULL,
    IN p_ghi_chu TEXT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ton_kho_cu INT;
BEGIN
    -- 1. Kiem tra so luong nhap
    IF p_so_luong IS NULL OR p_so_luong <= 0 THEN
        RAISE EXCEPTION
            'So luong nhap phai lon hon 0.';
    END IF;

    -- 2. Kiem tra don gia nhap neu duoc cung cap
    IF p_don_gia_nhap IS NOT NULL
       AND p_don_gia_nhap <= 0 THEN
        RAISE EXCEPTION
            'Don gia nhap phai lon hon 0.';
    END IF;

    -- 3. Kiem tra mat hang va khoa dong du lieu
    SELECT ton_kho
    INTO v_ton_kho_cu
    FROM hang_hoa
    WHERE ma_hang = p_ma_hang
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Ma hang % khong ton tai.', p_ma_hang;
    END IF;

    -- 4. Ghi nhan phieu nhap kho
    INSERT INTO phieu_nhap_kho (
        ma_hang,
        so_luong,
        don_gia_nhap,
        ghi_chu
    )
    VALUES (
        p_ma_hang,
        p_so_luong,
        p_don_gia_nhap,
        p_ghi_chu
    );

    -- 5. Cap nhat ton kho va tra ve ket qua
    UPDATE hang_hoa
    SET ton_kho = ton_kho + p_so_luong
    WHERE ma_hang = p_ma_hang
    RETURNING ton_kho INTO p_ton_kho_moi;

    -- 6. Thong bao ket qua
    RAISE NOTICE
        'Nhap kho thanh cong. Ma hang: %, Ton cu: %, So luong nhap: %, Ton moi: %.',
        p_ma_hang,
        v_ton_kho_cu,
        p_so_luong,
        p_ton_kho_moi;

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Nhap kho that bai: %', SQLERRM;
        RAISE;
END;
$$;

-- ============================================================================
-- De tai DT01: Xay dung co so du lieu ban hang sieu thi mini
-- File: 04_procedures.sql
-- Phan cua Phuc: sp_lap_hoa_don
-- Quy tac nghiep vu hien thuc: R4, R5, R6
-- ============================================================================

-- Tac gia: Đồng Ngọc Phúc
CREATE OR REPLACE PROCEDURE sp_lap_hoa_don(
    IN p_ma_khach INT,
    IN p_danh_sach_hang JSONB,
    INOUT p_ma_hoa_don INT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_item JSONB;
    v_ma_hang INT;
    v_so_luong INT;
    v_don_gia NUMERIC(12, 2);
    v_ton_kho INT;
    v_tong_tien NUMERIC(14, 2) := 0;
BEGIN
    -- 1. Kiem tra khach hang ton tai (R4)
    IF NOT EXISTS (
        SELECT 1
        FROM khach_hang
        WHERE ma_khach = p_ma_khach
    ) THEN
        RAISE EXCEPTION 'Khach hang co ma % khong ton tai.', p_ma_khach;
    END IF;

    -- 2. Kiem tra danh sach JSONB phai la mang va khong rong (R4)
    IF p_danh_sach_hang IS NULL
       OR jsonb_typeof(p_danh_sach_hang) <> 'array'
       OR jsonb_array_length(p_danh_sach_hang) = 0 THEN
        RAISE EXCEPTION 'Danh sach mat hang phai la mang JSONB khong rong.';
    END IF;

    -- 3. Tao hoa don moi o trang thai 'da_lap' va lay ma_hoa_don vua tao
    INSERT INTO hoa_don (ma_khach, ngay_lap, tong_tien, trang_thai)
    VALUES (p_ma_khach, LOCALTIMESTAMP, 0, 'da_lap')
    RETURNING ma_hoa_don INTO p_ma_hoa_don;

    -- 4. Duyet tung mat hang trong danh sach JSONB
    FOR v_item IN
        SELECT * FROM jsonb_array_elements(p_danh_sach_hang)
    LOOP
        -- Kiem tra phan tu co du 2 truong ma_hang va so_luong
        IF NOT (v_item ? 'ma_hang' AND v_item ? 'so_luong') THEN
            RAISE EXCEPTION 'Moi phan tu phai co du 2 truong ma_hang va so_luong: %', v_item;
        END IF;

        v_ma_hang := (v_item ->> 'ma_hang')::INT;
        v_so_luong := (v_item ->> 'so_luong')::INT;

        -- Kiem tra so luong > 0
        IF v_so_luong IS NULL OR v_so_luong <= 0 THEN
            RAISE EXCEPTION 'So luong cua mat hang % phai lon hon 0 (gia tri nhan: %).',
                v_ma_hang, v_so_luong;
        END IF;

        -- Khoa dong hang hoa bang SELECT ... FOR UPDATE
        SELECT don_gia, ton_kho
        INTO v_don_gia, v_ton_kho
        FROM hang_hoa
        WHERE ma_hang = v_ma_hang
        FOR UPDATE;

        -- Kiem tra ma hang ton tai
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Mat hang co ma % khong ton tai.', v_ma_hang;
        END IF;

        -- Kiem tra ton kho du (R5)
        IF v_ton_kho < v_so_luong THEN
            RAISE EXCEPTION 'Mat hang % khong du ton kho (ton hien tai: %, can ban: %). Toan bo hoa don bi huy.',
                v_ma_hang, v_ton_kho, v_so_luong;
        END IF;

        -- 5. Chen chi tiet hoa don
        -- Khong tu tru kho trong thu tuc! Trigger trg_tru_kho cua Tram se tu dong tru kho (R6).
        INSERT INTO chi_tiet_hoa_don (ma_hoa_don, ma_hang, so_luong, don_gia_ban)
        VALUES (p_ma_hoa_don, v_ma_hang, v_so_luong, v_don_gia);
    END LOOP;

    -- 6. Tinh lai tong tien hoa don tu cac dong chi tiet da chen
    SELECT COALESCE(SUM(so_luong * don_gia_ban), 0)
    INTO v_tong_tien
    FROM chi_tiet_hoa_don
    WHERE ma_hoa_don = p_ma_hoa_don;

    UPDATE hoa_don
    SET tong_tien = v_tong_tien
    WHERE ma_hoa_don = p_ma_hoa_don;

    -- 7. Khong viet COMMIT / ROLLBACK thu cong trong thu tuc.
    -- Neu co loi o bat ky dong nao, PostgreSQL tu dong rollback toan bo lenh CALL nay.
END;
$$;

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

-- Quân | 4.2d
CREATE OR REPLACE PROCEDURE sp_them_khach_hang(
    IN p_ho_ten text,
    IN p_so_dien_thoai text DEFAULT NULL,
    INOUT p_ma_khach integer DEFAULT NULL
)
LANGUAGE plpgsql AS $$
BEGIN
    p_ho_ten := NULLIF(btrim(p_ho_ten, E' \t\r\n'), '');
    IF p_ho_ten IS NULL THEN
        RAISE EXCEPTION 'Họ tên không được để trống.' USING ERRCODE = '22023';
    END IF;

    -- UNIQUE xử lý cả trường hợp hai giao dịch cùng đăng ký một số.
    INSERT INTO khach_hang (ho_ten, so_dien_thoai)
    VALUES (p_ho_ten, NULLIF(btrim(p_so_dien_thoai, E' \t\r\n'), ''))
    ON CONFLICT ON CONSTRAINT uq_khach_hang_sdt DO NOTHING
    RETURNING ma_khach INTO p_ma_khach;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Số điện thoại đã được đăng ký.'
            USING ERRCODE = '23505', CONSTRAINT = 'uq_khach_hang_sdt';
    END IF;
END;
$$;
