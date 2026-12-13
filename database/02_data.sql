-- ============================================================================
-- De tai DT01: Xay dung co so du lieu ban hang sieu thi mini
-- File: 02_data.sql
-- Thu tu chay: 01_schema.sql -> 02_data.sql -> 05_functions.sql -> 06_triggers.sql
-- Mo ta: Sinh du lieu mau bang generate_series (chay truoc 06_triggers.sql)
--        - danh_muc: 20 dong
--        - hang_hoa: 40 dong (ma_hang 1, 2, 3 co ton_kho cuoi = 100 cho kich ban A/B/C)
--        - khach_hang: 60 dong (khach 56..60 chua co hoa don)
--        - hoa_don: 220 dong (200 da_lap, 20 da_huy), ngay_lap trong khoang 82 ngay gan day
--        - chi_tiet_hoa_don: 660 dong (mat hang 38, 39, 40 chua duoc ban)
--        - phieu_nhap_kho: 80 dong (khop 100% voi ton_kho = tong_nhap - tong_ban_da_lap)
-- Tac gia: Đoàn Thùy Thảo Trâm
-- ============================================================================

SET client_encoding = 'UTF8';

-- Go trigger truoc khi nap du lieu mau, tranh tru kho lan thu hai khi chay lai.
-- 06_triggers.sql se tao lai trg_tru_kho sau khi file nay chay xong.
DROP TRIGGER IF EXISTS trg_tru_kho ON chi_tiet_hoa_don;

-- Don dep du lieu cu neu chay lai
TRUNCATE TABLE
    chi_tiet_hoa_don,
    hoa_don,
    phieu_nhap_kho,
    hang_hoa,
    khach_hang,
    danh_muc
RESTART IDENTITY CASCADE;

-- ============================================================================
-- 1. Nap 20 danh muc bang generate_series
-- ============================================================================
WITH ds_danh_muc AS (
    SELECT
        gs AS ma_danh_muc,
        (ARRAY[
            'Nước giải khát',
            'Sữa và chế phẩm sữa',
            'Mì, phở, cháo ăn liền',
            'Gạo và ngũ cốc',
            'Dầu ăn và gia vị',
            'Bánh kẹo',
            'Snack và đồ ăn vặt',
            'Cà phê và trà',
            'Nước đóng chai',
            'Bia và đồ uống có cồn',
            'Hóa mỹ phẩm',
            'Chăm sóc răng miệng',
            'Giặt giũ và tẩy rửa',
            'Giấy sinh hoạt',
            'Thực phẩm đông lạnh',
            'Trái cây và rau củ',
            'Thịt, cá, trứng',
            'Đồ hộp và thực phẩm khô',
            'Văn phòng phẩm',
            'Đồ dùng gia đình'
        ])[gs] AS ten_danh_muc,
        (ARRAY[
            'Nước ngọt có ga, trà đóng chai và nước tăng lực',
            'Sữa tươi, sữa chua và các sản phẩm từ sữa',
            'Thực phẩm ăn liền tiện lợi dùng hằng ngày',
            'Gạo sạch đóng túi, yến mạch và ngũ cốc dinh dưỡng',
            'Dầu ăn, nước mắm, nước tương và gia vị nấu ăn',
            'Bánh quy, bánh bông lan và các loại kẹo',
            'Snack khoai tây, hạt rang và đồ ăn vặt đóng gói',
            'Cà phê hòa tan, cà phê rang xay và trà túi lọc',
            'Nước khoáng thiên nhiên và nước tinh khiết đóng chai',
            'Các loại bia lon và đồ uống lên men cho người trưởng thành',
            'Sữa tắm, dầu gội và sản phẩm chăm sóc cá nhân',
            'Kem đánh răng, bàn chải và nước súc miệng',
            'Nước giặt, nước xả vải và dung dịch tẩy rửa nhà bếp',
            'Khăn giấy hộp, khăn ăn và giấy vệ sinh gia đình',
            'Thực phẩm chế biến sẵn bảo quản lạnh',
            'Rau củ quả tươi sạch và trái cây theo mùa',
            'Thịt tươi, cá đóng khay và trứng gia cầm kiểm dịch',
            'Thực phẩm đóng hộp, gia vị khô và nấm khô',
            'Bút viết, tập vở và dụng cụ học tập văn phòng',
            'Pin, túi đựng rác và vật dụng tiện ích trong nhà'
        ])[gs] AS mo_ta
    FROM generate_series(1, 20) AS gs
)
INSERT INTO danh_muc (ma_danh_muc, ten_danh_muc, mo_ta)
SELECT ma_danh_muc, ten_danh_muc, mo_ta
FROM ds_danh_muc;

-- ============================================================================
-- 2. Nap 40 mat hang bang generate_series (ton_kho khoi tao = 0, tinh lai o buoc 6)
-- ============================================================================
WITH ds_hang_hoa AS (
    SELECT
        gs AS ma_hang,
        (ARRAY[
            'Nước ngọt Coca-Cola lon 320ml',
            'Trà xanh Không Độ chai 455ml',
            'Sữa tươi Vinamilk 100% hộp 1L',
            'Sữa chua uống Yakult lốc 5 chai',
            'Mì Hảo Hảo tôm chua cay gói 75g',
            'Phở bò Vifon gói 65g',
            'Gạo ST25 túi 5kg',
            'Yến mạch Quaker hộp 500g',
            'Dầu ăn Neptune Light chai 1L',
            'Nước mắm Nam Ngư chai 750ml',
            'Bánh quy Cosy hộp 336g',
            'Kẹo ngậm Halls túi 50g',
            'Snack khoai tây Lay''s vị tự nhiên 95g',
            'Đậu phộng Tân Tân hũ 150g',
            'Cà phê hòa tan G7 hộp 21 gói',
            'Trà túi lọc Lipton hộp 25 gói',
            'Nước khoáng LaVie chai 500ml',
            'Nước tinh khiết Aquafina thùng 24 chai',
            'Bia Tiger lon 330ml',
            'Bia Heineken Silver lon 330ml',
            'Sữa tắm Lifebuoy chai 800g',
            'Dầu gội Clear Men chai 630g',
            'Kem đánh răng Colgate Optic White 100g',
            'Bàn chải P/S Lông Tơ Mềm Mại',
            'Nước giặt OMO Matic túi 2.2kg',
            'Nước rửa chén Sunlight chanh 750g',
            'Khăn giấy hộp Pulppy 180 tờ',
            'Giấy vệ sinh Bless You lốc 10 cuộn',
            'Xúc xích Vissan gói 500g',
            'Chả giò Cầu Tre gói 500g',
            'Táo Envy nhập khẩu túi 1kg',
            'Cà chua bi Đà Lạt hộp 500g',
            'Trứng gà ta Ba Huân hộp 10 quả',
            'Ức gà phi lê khay 500g',
            'Cá mòi sốt cà 3 Cô Gái hộp 155g',
            'Nấm hương khô túi 100g',
            'Bút bi Thiên Long TL-027 hộp 20 cây',
            'Vở học sinh Campus 200 trang',
            'Pin kiềm AA Energizer vỉ 4 viên',
            'Túi đựng rác tự hủy cuộn 3 cái'
        ])[gs] AS ten_hang,
        ((gs - 1) / 2) + 1 AS ma_danh_muc,
        (ARRAY[
            'Lon', 'Chai', 'Hộp', 'Lốc', 'Gói', 'Gói', 'Túi', 'Hộp',
            'Chai', 'Chai', 'Hộp', 'Túi', 'Gói', 'Hũ', 'Hộp', 'Hộp',
            'Chai', 'Thùng', 'Lon', 'Lon', 'Chai', 'Chai', 'Tuýp', 'Cái',
            'Túi', 'Chai', 'Hộp', 'Lốc', 'Gói', 'Gói', 'Túi', 'Hộp',
            'Hộp', 'Khay', 'Hộp', 'Túi', 'Hộp', 'Quyển', 'Vỉ', 'Cuộn'
        ])[gs] AS don_vi_tinh,
        (ARRAY[
            10000, 12000, 36000, 26000, 4500, 8500, 175000, 65000,
            54000, 42000, 52000, 18000, 22000, 32000, 58000, 44000,
            5000, 108000, 17000, 21000, 145000, 168000, 48000, 24000,
            139000, 31000, 25000, 72000, 64000, 56000, 115000, 28000,
            35000, 49000, 22000, 45000, 78000, 19000, 55000, 29000
        ])[gs]::NUMERIC(12, 2) AS don_gia
    FROM generate_series(1, 40) AS gs
)
INSERT INTO hang_hoa (ma_hang, ten_hang, ma_danh_muc, don_vi_tinh, don_gia, ton_kho)
SELECT ma_hang, ten_hang, ma_danh_muc, don_vi_tinh, don_gia, 0
FROM ds_hang_hoa;

-- ============================================================================
-- 3. Nap 60 khach hang bang generate_series (khach 56..60 chua co hoa don)
-- ============================================================================
WITH ds_khach AS (
    SELECT
        gs AS ma_khach,
        (ARRAY['Nguyễn', 'Trần', 'Lê', 'Phạm', 'Hoàng', 'Huỳnh', 'Phan', 'Vũ', 'Đặng', 'Bùi'])[((gs - 1) % 10) + 1]
        || ' ' ||
        (ARRAY['Văn', 'Thị', 'Minh', 'Ngọc', 'Hoàng', 'Thanh'])[( (gs - 1) / 10 ) % 6 + 1]
        || ' ' ||
        (ARRAY['An', 'Bình', 'Châu', 'Dũng', 'Giang', 'Hà', 'Hùng', 'Khánh', 'Lan', 'Long', 'Mai', 'Nam'])[((gs * 7) % 12) + 1]
        AS ho_ten,
        '09' || lpad((10000000 + gs * 137)::TEXT, 8, '0') AS so_dien_thoai,
        'Số ' || (10 + gs) || ' Đường ' || ((gs - 1) % 15 + 1) || ', TP. Hồ Chí Minh' AS dia_chi,
        CURRENT_DATE - ((120 - gs)::TEXT || ' days')::INTERVAL AS ngay_dang_ky
    FROM generate_series(1, 60) AS gs
)
INSERT INTO khach_hang (ma_khach, ho_ten, so_dien_thoai, dia_chi, ngay_dang_ky)
SELECT ma_khach, ho_ten, so_dien_thoai, dia_chi, ngay_dang_ky::DATE
FROM ds_khach;

-- ============================================================================
-- 4. Nap 220 hoa don bang generate_series
--    - Hoa don 1..200: trang_thai = 'da_lap'
--    - Hoa don 201..220: trang_thai = 'da_huy'
--    - ngay_lap phan bo trong khoang 82 ngay gan nhat (dam bao co du lieu 30 ngay qua)
-- ============================================================================
WITH ds_hoa_don AS (
    SELECT
        gs AS ma_hoa_don,
        -- Chi gan hoa don cho khach hang 1..55; de khach 56..60 chua mua hang
        ((gs - 1) % 55) + 1 AS ma_khach,
        LOCALTIMESTAMP
            - (((220 - gs) * 9)::TEXT || ' hours')::INTERVAL
            - (((gs % 45))::TEXT || ' minutes')::INTERVAL AS ngay_lap,
        CASE
            WHEN gs <= 200 THEN 'da_lap'
            ELSE 'da_huy'
        END AS trang_thai,
        CASE
            WHEN gs <= 200 THEN 'Hóa đơn bán lẻ mẫu #' || gs
            ELSE 'Hóa đơn mẫu đã hủy #' || gs
        END AS ghi_chu
    FROM generate_series(1, 220) AS gs
)
INSERT INTO hoa_don (ma_hoa_don, ma_khach, ngay_lap, tong_tien, trang_thai, ghi_chu)
SELECT ma_hoa_don, ma_khach, ngay_lap, 0, trang_thai, ghi_chu
FROM ds_hoa_don;

-- ============================================================================
-- 5. Nap 660 chi tiet hoa don (3 mat hang khac nhau cho moi hoa don)
--    - Dung phep chia du mod 37 voi buoc nhay 7 (gcd(7, 37) = 1) de dam bao
--      3 ma_hang trong cung 1 hoa don luon phan biet tuyet doi, khong trung PK
--    - Mat hang 38, 39, 40 co tinh de chua ban cho truy van tap hop (Q3)
-- ============================================================================
WITH ds_chi_tiet AS (
    SELECT
        hd.ma_hoa_don,
        (((hd.ma_hoa_don * 3) + (slot.k * 7)) % 37) + 1 AS ma_hang,
        ((hd.ma_hoa_don + slot.k * 2) % 5) + 1 AS so_luong
    FROM generate_series(1, 220) AS hd(ma_hoa_don)
    CROSS JOIN generate_series(0, 2) AS slot(k)
)
INSERT INTO chi_tiet_hoa_don (ma_hoa_don, ma_hang, so_luong, don_gia_ban)
SELECT
    ct.ma_hoa_don,
    ct.ma_hang,
    ct.so_luong,
    hh.don_gia
FROM ds_chi_tiet ct
JOIN hang_hoa hh ON hh.ma_hang = ct.ma_hang;

-- Cap nhat tong_tien chinh xac cho toan bo 220 hoa don
UPDATE hoa_don hd
SET tong_tien = COALESCE((
    SELECT SUM(ct.so_luong * ct.don_gia_ban)
    FROM chi_tiet_hoa_don ct
    WHERE ct.ma_hoa_don = hd.ma_hoa_don
), 0);

-- ============================================================================
-- 6. Nap 80 phieu nhap kho (2 dot nhap cho moi mat hang trong 40 mat hang)
--    Dong thoi tinh ton_kho cuoi cung sao cho:
--      - ton_kho = tong_nhap - tong_ban (chi tinh hoa don 'da_lap')
--      - Ma hang 1, 2, 3 co ton_kho dung bang 100 (phuc vu 3 kich ban A/B/C)
--      - Ma hang 34, 35, 36, 37 co ton_kho thap (5, 8, 10, 12) de test Q4
-- ============================================================================
WITH tong_ban_da_lap AS (
    SELECT
        hh.ma_hang,
        COALESCE(SUM(
            CASE WHEN hd.trang_thai = 'da_lap' THEN ct.so_luong ELSE 0 END
        ), 0)::INT AS da_ban
    FROM hang_hoa hh
    LEFT JOIN chi_tiet_hoa_don ct ON ct.ma_hang = hh.ma_hang
    LEFT JOIN hoa_don hd ON hd.ma_hoa_don = ct.ma_hoa_don
    GROUP BY hh.ma_hang
),
ke_hoach_ton AS (
    SELECT
        tb.ma_hang,
        tb.da_ban,
        CASE
            WHEN tb.ma_hang IN (1, 2, 3) THEN 100
            WHEN tb.ma_hang = 34 THEN 5
            WHEN tb.ma_hang = 35 THEN 8
            WHEN tb.ma_hang = 36 THEN 10
            WHEN tb.ma_hang = 37 THEN 12
            ELSE 45 + ((tb.ma_hang * 11) % 60)
        END AS ton_muc_tieu
    FROM tong_ban_da_lap tb
),
tong_nhap_can AS (
    SELECT
        ma_hang,
        (da_ban + ton_muc_tieu) AS tong_nhap
    FROM ke_hoach_ton
),
dot_nhap AS (
    SELECT
        tn.ma_hang,
        dot.lan_nhap,
        CASE
            WHEN dot.lan_nhap = 1 THEN GREATEST(1, tn.tong_nhap / 2)
            ELSE tn.tong_nhap - GREATEST(1, tn.tong_nhap / 2)
        END AS so_luong,
        ROUND(hh.don_gia * 0.78, 2) AS don_gia_nhap,
        LOCALTIMESTAMP
            - (CASE WHEN dot.lan_nhap = 1 THEN '100 days' ELSE '45 days' END)::INTERVAL
            + ((tn.ma_hang % 12)::TEXT || ' hours')::INTERVAL AS ngay_nhap,
        'Nhập kho định kỳ đợt ' || dot.lan_nhap || ' - mã hàng ' || tn.ma_hang AS ghi_chu
    FROM tong_nhap_can tn
    JOIN hang_hoa hh ON hh.ma_hang = tn.ma_hang
    CROSS JOIN (VALUES (1), (2)) AS dot(lan_nhap)
)
INSERT INTO phieu_nhap_kho (ma_hang, so_luong, don_gia_nhap, ngay_nhap, ghi_chu)
SELECT ma_hang, so_luong, don_gia_nhap, ngay_nhap, ghi_chu
FROM dot_nhap
WHERE so_luong > 0
ORDER BY ngay_nhap, ma_hang;

-- Cap nhat ton_kho cua hang_hoa bang tong_nhap - tong_ban ('da_lap')
UPDATE hang_hoa hh
SET ton_kho =
    COALESCE((SELECT SUM(pn.so_luong) FROM phieu_nhap_kho pn WHERE pn.ma_hang = hh.ma_hang), 0)
    - COALESCE((
        SELECT SUM(ct.so_luong)
        FROM chi_tiet_hoa_don ct
        JOIN hoa_don hd ON hd.ma_hoa_don = ct.ma_hoa_don
        WHERE ct.ma_hang = hh.ma_hang
          AND hd.trang_thai = 'da_lap'
    ), 0);

-- ============================================================================
-- 7. Dong bo lai gia tri sequence cho cac bang dung IDENTITY
-- ============================================================================
SELECT setval(pg_get_serial_sequence('danh_muc', 'ma_danh_muc'), COALESCE((SELECT MAX(ma_danh_muc) FROM danh_muc), 1));
SELECT setval(pg_get_serial_sequence('hang_hoa', 'ma_hang'), COALESCE((SELECT MAX(ma_hang) FROM hang_hoa), 1));
SELECT setval(pg_get_serial_sequence('khach_hang', 'ma_khach'), COALESCE((SELECT MAX(ma_khach) FROM khach_hang), 1));
SELECT setval(pg_get_serial_sequence('hoa_don', 'ma_hoa_don'), COALESCE((SELECT MAX(ma_hoa_don) FROM hoa_don), 1));
SELECT setval(pg_get_serial_sequence('phieu_nhap_kho', 'ma_phieu_nhap'), COALESCE((SELECT MAX(ma_phieu_nhap) FROM phieu_nhap_kho), 1));
