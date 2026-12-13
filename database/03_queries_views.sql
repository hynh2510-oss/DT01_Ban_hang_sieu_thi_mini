-- ============================================================================
-- View v_hoa_don_chi_tiet, Q4, Q5, Q6
-- ============================================================================

-- Tac gia: Phan Thi Thanh Huyen
CREATE OR REPLACE VIEW v_hoa_don_chi_tiet AS
SELECT
    hd.ma_hoa_don, hd.ngay_lap, hd.trang_thai,
    kh.ma_khach, kh.ho_ten,
    hh.ma_hang, hh.ten_hang,
    ct.so_luong, ct.don_gia_ban,
    ct.so_luong * ct.don_gia_ban AS thanh_tien
FROM hoa_don hd
JOIN khach_hang kh       ON kh.ma_khach = hd.ma_khach
JOIN chi_tiet_hoa_don ct ON ct.ma_hoa_don = hd.ma_hoa_don
JOIN hang_hoa hh         ON hh.ma_hang = ct.ma_hang;

-- Q4: hang ton kho thap hon muc trung binh (truy van long)
SELECT ma_hang, ten_hang, ton_kho
FROM hang_hoa
WHERE ton_kho < (SELECT AVG(ton_kho) FROM hang_hoa)
ORDER BY ton_kho, ma_hang;

-- Q5: top 5 hang ban chay trong 30 ngay gan nhat (CTE)
WITH ban_30_ngay AS (
    SELECT ct.ma_hang, SUM(ct.so_luong) AS tong_sl
    FROM chi_tiet_hoa_don ct
    JOIN hoa_don hd ON hd.ma_hoa_don = ct.ma_hoa_don
    WHERE hd.trang_thai = 'da_lap'
      AND hd.ngay_lap >= LOCALTIMESTAMP - INTERVAL '30 days'
    GROUP BY ct.ma_hang
)
SELECT hh.ma_hang, hh.ten_hang, b.tong_sl
FROM ban_30_ngay b
JOIN hang_hoa hh ON hh.ma_hang = b.ma_hang
ORDER BY b.tong_sl DESC, hh.ma_hang
LIMIT 5;

-- Q6: khach co tong chi tieu cao hon trung binh (CTE)
WITH chi_tieu AS (
    SELECT ma_khach, SUM(tong_tien) AS tong_chi
    FROM hoa_don
    WHERE trang_thai = 'da_lap'
    GROUP BY ma_khach
)
SELECT kh.ma_khach, kh.ho_ten, ct.tong_chi
FROM chi_tieu ct
JOIN khach_hang kh ON kh.ma_khach = ct.ma_khach
WHERE ct.tong_chi > (SELECT AVG(tong_chi) FROM chi_tieu)
ORDER BY ct.tong_chi DESC;