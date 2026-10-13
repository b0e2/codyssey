# 도서 대여 DB

SQLite로 구성한 도서 대여 관리 데이터베이스입니다. 카테고리, 도서, 회원, 대여 기록 네 개의 테이블로 이루어져 있으며, 스키마·샘플 데이터·조회 쿼리를 SQL 파일로 관리합니다.

## 테이블

![ERD](docs/erd.png)

- `category` 1 : N `book` (`book.category_id`)
- `member` 1 : N `rental` (`rental.member_id`)
- `book` 1 : N `rental` (`rental.book_id`)

대여 기간은 14일, 연체료는 하루 100원입니다. `rental.status`는 `RENTED`, `RETURNED`, `OVERDUE` 중 하나입니다.

## 실행

SQLite 3.33 이상(`-table` 출력 모드)에서 저장소 루트에서 실행합니다. 파일 번호 순서대로 실행하며, 쿼리에 수정·삭제가 포함되어 있으므로 매번 DB를 새로 만듭니다.

```bash
rm -f b6-1.db
sqlite3 b6-1.db < sql/01_schema.sql
sqlite3 b6-1.db < sql/02_seed.sql
sqlite3 -header -table -echo b6-1.db < sql/03_queries.sql > results/03_queries.txt 2>&1
```

`sql/bonus/`의 파일은 `02_seed.sql`까지 실행한 DB에서 실행합니다.

```bash
sqlite3 -header -table -echo b6-1.db < sql/bonus/report.sql > results/bonus/report.txt 2>&1
```

SQLite는 FK 검사가 연결마다 꺼진 상태로 시작하므로 각 SQL 파일 첫 줄에서 `PRAGMA foreign_keys = ON;`을 실행합니다. 날짜 조건은 결과 재현을 위해 기준일 `2026-10-13`으로 고정했습니다. SQLite 전용 문법은 해당 쿼리에 주석으로 표시했습니다.

## 구성

```text
sql/
├── 01_schema.sql           테이블, PK·FK, 제약조건
├── 02_seed.sql             샘플 데이터 (category 10, book 20, member 12, rental 31)
├── 03_queries.sql          조회·조인·집계·서브쿼리·수정·삭제·인덱스 쿼리 18개
└── bonus/
    ├── join_vs_subquery.sql   같은 조회의 JOIN, 서브쿼리 비교
    ├── fk_violation.sql       FK 제약 위반과 수정 순서
    └── report.sql             월별 대여 추이, 카테고리별 비중, 회원별 연체율
results/                    각 SQL 실행 결과 (쿼리와 결과를 함께 출력)
docs/erd.png                ERD
```

## 쿼리

1. 2015년 이후 출간 도서 가격순 조회
2. 미반납 대여 반납 예정일순 조회
3. 최근 가입 회원 5명
4. 최근 30일 대여 기록
5. 제목 키워드 검색
6. 최근 대여 10건과 회원·도서 정보 (INNER JOIN)
7. 도서와 카테고리 이름 (INNER JOIN)
8. 반납 예정일이 지난 미반납 대여와 회원 연락처 (INNER JOIN)
9. 전체 도서의 대여 가능 여부 (LEFT JOIN)
10. 회원별 대여 횟수 (LEFT JOIN, COUNT)
11. 카테고리별 도서 수와 평균 가격 (COUNT, AVG)
12. 회원별 대여 횟수와 연체료 합계 (SUM, HAVING)
13. 인기 도서 3위까지 (RANK)
14. 대여 기록이 없는 회원 (서브쿼리)
15. 평균 가격보다 비싼 도서 (서브쿼리)
16. 연체 상태 변경 (UPDATE)
17. 대여 기록이 없는 휴면 회원 삭제 (DELETE)
18. `rental.member_id` 인덱스와 실행 계획 비교 (CREATE INDEX)
