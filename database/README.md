# Chạy DT01 trên PostgreSQL 18

Dùng psql từ thư mục chứa database/. Chỉ dùng cơ sở dữ liệu thử nghiệm mới vì 01_schema.sql xóa bảng cũ. Dừng nếu bất kỳ lệnh nào báo lỗi.

```sh
createdb dt01_demo
psql -X -v ON_ERROR_STOP=1 -d dt01_demo -f database/01_schema.sql -f database/02_data.sql -f database/03_queries_views.sql -f database/04_procedures.sql -f database/05_functions.sql -f database/06_triggers.sql
pg_dump -Fc -f database.backup dt01_demo
createdb dt01_copy
pg_restore -e -O -d dt01_copy database.backup
psql -X -v ON_ERROR_STOP=1 -d dt01_copy -f database/07_tests.sql
```

Để kiểm tra bản sao lưu đi kèm, chỉ chạy ba lệnh cuối. Trong repo, dùng đường dẫn backup/database.backup. Trong ZIP, database.backup nằm ở thư mục gốc. Tệp kiểm thử có lệnh riêng của psql. Các giao dịch thử có thể làm tăng bộ đếm identity kể cả khi rollback.
