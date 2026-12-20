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
