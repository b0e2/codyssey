# 도서 대여 DB

작은 도서관의 대여 데이터를 SQLite로 설계했습니다. 카테고리, 도서, 회원, 대여 기록 네 개의 테이블을 만들고 샘플 데이터와 조회 쿼리를 작성했습니다.

## 테이블

![ERD](docs/erd.png)

- 도서는 하나의 카테고리에 속합니다. (`book.category_id`)
- 대여 기록은 회원과 도서를 연결합니다. (`rental.member_id`, `rental.book_id`)

샘플 데이터는 대여 기간 14일, 연체료 하루 100원을 기준으로 작성했습니다.

## 실행

SQLite 3.33 이상에서 실행합니다. `codyssey` 저장소 루트에서 다음 명령을 실행합니다.

```bash
cd b/b6/b6-1
sqlite3 b6-1.db < sql/01_schema.sql
sqlite3 b6-1.db < sql/02_seed.sql
sqlite3 -header -table -echo b6-1.db < sql/03_queries.sql
```

`03_queries.sql`에는 UPDATE와 DELETE가 있어서, 다시 실행할 때는 `b6-1.db`를 지우고 처음부터 실행합니다. `sql/bonus/`의 파일은 `02_seed.sql`까지 실행한 DB에서 실행합니다.

SQLite는 외래 키 검사가 기본으로 꺼져 있어 각 SQL 파일 앞부분에서 `PRAGMA foreign_keys = ON;`으로 켭니다. 날짜 조건은 2026-10-13을 기준으로 했습니다.

## 파일

```text
sql/
├── 01_schema.sql
├── 02_seed.sql
├── 03_queries.sql
└── bonus/
    ├── join_vs_subquery.sql
    ├── fk_violation.sql
    └── report.sql
results/
docs/erd.png
```

- `01_schema.sql`: 테이블, 기본 키, 외래 키, 제약조건
- `02_seed.sql`: 카테고리 10, 도서 20, 회원 12, 대여 기록 31건
- `03_queries.sql`: 조회, 조인, 집계, 서브쿼리, 수정, 삭제, 인덱스 쿼리 18개
- `join_vs_subquery.sql`: 같은 조회를 JOIN과 서브쿼리로 작성하고 결과와 실행 계획 비교
- `fk_violation.sql`: 외래 키 위반 입력과 수정 방법 (성공한 변경은 ROLLBACK)
- `report.sql`: 월별 대여 건수, 카테고리별 대여 비중, 회원별 연체율
- `results/`: 각 SQL 파일의 실행 결과
