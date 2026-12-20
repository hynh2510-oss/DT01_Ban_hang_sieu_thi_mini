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
