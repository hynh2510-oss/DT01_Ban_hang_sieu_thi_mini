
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

-- ============================================================================
-- De tai DT01: Xay dung co so du lieu ban hang sieu thi mini
-- File: 03_queries_views.sql (phan cua Linh)
-- Noi dung: Q1 (JOIN nhieu bang), Q2 (GROUP BY + HAVING), Q3 (EXCEPT),
--           materialized view mv_doanh_thu_ngay
-- Thu tu chay: 01_schema.sql -> 02_data.sql -> 03_queries_views.sql
-- Luu y: Q4-Q6 va v_hoa_don_chi_tiet do Huyen phu trach (cung file nay).
-- ============================================================================

SET client_encoding = 'UTF8';

-- ----------------------------------------------------------------------------
-- Q1: Chi tiet hoa don kem ten khach, ten hang va danh muc (JOIN 5 bang)
-- Lay 20 dong cua cac hoa don da lap, moi nhat truoc.
-- ----------------------------------------------------------------------------
-- Tac gia: Linh
SELECT
    hd.ma_hoa_don,
    hd.ngay_lap,
    kh.ho_ten,
    hh.ten_hang,
    dm.ten_danh_muc,
    ct.so_luong,
    ct.don_gia_ban,
    ct.so_luong * ct.don_gia_ban AS thanh_tien
FROM hoa_don hd
JOIN khach_hang kh       ON kh.ma_khach    = hd.ma_khach
JOIN chi_tiet_hoa_don ct ON ct.ma_hoa_don  = hd.ma_hoa_don
JOIN hang_hoa hh         ON hh.ma_hang     = ct.ma_hang
JOIN danh_muc dm         ON dm.ma_danh_muc = hh.ma_danh_muc
WHERE hd.trang_thai = 'da_lap'
ORDER BY hd.ngay_lap DESC, hd.ma_hoa_don DESC, ct.ma_hang
LIMIT 20;

-- ----------------------------------------------------------------------------
-- Q2: Doanh thu theo danh muc (GROUP BY + HAVING)
-- Chi giu danh muc co doanh thu tu 5.000.000 dong tro len.
-- ----------------------------------------------------------------------------
-- Tac gia: Linh
SELECT
    dm.ma_danh_muc,
    dm.ten_danh_muc,
    COUNT(DISTINCT ct.ma_hoa_don)         AS so_hoa_don,
    SUM(ct.so_luong)                      AS tong_so_luong,
    SUM(ct.so_luong * ct.don_gia_ban)     AS doanh_thu
FROM danh_muc dm
JOIN hang_hoa hh         ON hh.ma_danh_muc = dm.ma_danh_muc
JOIN chi_tiet_hoa_don ct ON ct.ma_hang     = hh.ma_hang
JOIN hoa_don hd          ON hd.ma_hoa_don  = ct.ma_hoa_don
WHERE hd.trang_thai = 'da_lap'
GROUP BY dm.ma_danh_muc, dm.ten_danh_muc
HAVING SUM(ct.so_luong * ct.don_gia_ban) >= 5000000
ORDER BY doanh_thu DESC, dm.ma_danh_muc;

-- ----------------------------------------------------------------------------
-- Q3: Mat hang chua tung ban duoc (phep toan tap hop EXCEPT)
-- = tat ca mat hang  EXCEPT  mat hang co trong hoa don da lap.
-- Mat hang chi xuat hien trong hoa don da huy van duoc xem la chua ban.
-- ----------------------------------------------------------------------------
-- Tac gia: Linh
SELECT hh.ma_hang, hh.ten_hang
FROM hang_hoa hh
WHERE hh.ma_hang IN (
    SELECT ma_hang FROM hang_hoa
    EXCEPT
    SELECT ct.ma_hang
    FROM chi_tiet_hoa_don ct
    JOIN hoa_don hd ON hd.ma_hoa_don = ct.ma_hoa_don
    WHERE hd.trang_thai = 'da_lap'
)
ORDER BY hh.ma_hang;

-- ----------------------------------------------------------------------------
-- Materialized view mv_doanh_thu_ngay: so hoa don va doanh thu theo ngay
-- Chi tinh hoa don 'da_lap'. Du lieu duoc luu san, can REFRESH khi du lieu doi.
-- Chi muc UNIQUE theo ngay cho phep REFRESH MATERIALIZED VIEW CONCURRENTLY.
-- ----------------------------------------------------------------------------
-- Tac gia: Linh
DROP MATERIALIZED VIEW IF EXISTS mv_doanh_thu_ngay;
CREATE MATERIALIZED VIEW mv_doanh_thu_ngay AS
SELECT
    hd.ngay_lap::DATE   AS ngay,
    COUNT(*)            AS so_hoa_don,
    SUM(hd.tong_tien)   AS doanh_thu
FROM hoa_don hd
WHERE hd.trang_thai = 'da_lap'
GROUP BY hd.ngay_lap::DATE
WITH DATA;

CREATE UNIQUE INDEX uq_mv_doanh_thu_ngay_ngay ON mv_doanh_thu_ngay (ngay);
