-- 기준일: 2026-10-13 (결과 재현을 위해 현재 시각 대신 고정 날짜 사용)

-- SQLite 전용: FK 검사는 연결마다 기본으로 꺼져 있다
PRAGMA foreign_keys = ON;

-- Q01. [기본 조회] 2015년 이후 출간된 도서를 가격이 높은 순으로 조회
SELECT id, title, author, published_year, price
FROM book
WHERE published_year >= 2015
ORDER BY price DESC, id;

-- Q02. [기본 조회] 아직 반납되지 않은 대여 기록을 반납 예정일이 빠른 순으로 조회
SELECT id, member_id, book_id, rented_at, due_date
FROM rental
WHERE returned_at IS NULL
ORDER BY due_date;

-- Q03. [기본 조회] 가장 최근에 가입한 회원 5명 조회
SELECT id, name, email, joined_at
FROM member
ORDER BY joined_at DESC
LIMIT 5;

-- Q04. [기본 조회] 기준일로부터 최근 30일 동안의 대여 기록 조회
-- SQLite 전용: date(값, '-30 days') 날짜 연산
SELECT id, member_id, book_id, rented_at
FROM rental
WHERE rented_at >= date('2026-10-13', '-30 days')
ORDER BY rented_at;

-- Q05. [기본 조회] 제목에 '의 '가 들어간 도서 검색
SELECT id, title, author
FROM book
WHERE title LIKE '%의 %'
ORDER BY title;

-- Q06. [INNER JOIN] 최근 대여 10건에 회원 이름과 도서 제목을 붙여 조회
SELECT r.id, m.name AS member_name, b.title, r.rented_at, r.status
FROM rental r
INNER JOIN member m ON m.id = r.member_id
INNER JOIN book b ON b.id = r.book_id
ORDER BY r.rented_at DESC
LIMIT 10;

-- Q07. [INNER JOIN] 도서 목록을 카테고리 이름과 함께 카테고리·가격 순으로 조회
SELECT c.name AS category, b.title, b.author, b.price
FROM book b
INNER JOIN category c ON c.id = b.category_id
ORDER BY c.id, b.price DESC, b.id;

-- Q08. [INNER JOIN] 반납 예정일이 지났는데 반납되지 않은 대여와 회원 연락처 조회
-- SQLite 전용: julianday()로 날짜 차이 계산
SELECT r.id, m.name, m.phone, b.title, r.due_date,
       CAST(julianday('2026-10-13') - julianday(r.due_date) AS INTEGER) AS overdue_days
FROM rental r
INNER JOIN member m ON m.id = r.member_id
INNER JOIN book b ON b.id = r.book_id
WHERE r.returned_at IS NULL
  AND r.due_date < '2026-10-13'
ORDER BY overdue_days DESC;

-- Q09. [LEFT JOIN] 모든 도서의 현재 대여 가능 여부 조회 (대여 기록이 없는 도서 포함)
SELECT b.id, b.title,
       CASE WHEN r.id IS NULL THEN '대여 가능' ELSE '대여 중' END AS availability,
       r.due_date
FROM book b
LEFT JOIN rental r ON r.book_id = b.id AND r.returned_at IS NULL
ORDER BY b.id;

-- Q10. [집계] 회원별 대여 횟수 조회 (대여 기록이 없는 회원은 0)
SELECT m.id, m.name, COUNT(r.id) AS rental_count
FROM member m
LEFT JOIN rental r ON r.member_id = m.id
GROUP BY m.id, m.name
ORDER BY rental_count DESC, m.id;

-- Q11. [집계] 카테고리별 도서 수와 평균 가격 조회 (도서가 없는 카테고리 포함)
SELECT c.name AS category, COUNT(b.id) AS book_count, ROUND(AVG(b.price)) AS avg_price
FROM category c
LEFT JOIN book b ON b.category_id = c.id
GROUP BY c.id, c.name
ORDER BY book_count DESC, c.id;

-- Q12. [집계] 회원별 전체 대여 횟수와 연체료 합계 조회 (연체료가 있는 회원만)
SELECT m.name, COUNT(r.id) AS rental_count, SUM(r.late_fee) AS total_late_fee
FROM rental r
INNER JOIN member m ON m.id = r.member_id
GROUP BY m.id, m.name
HAVING SUM(r.late_fee) > 0
ORDER BY total_late_fee DESC;

-- Q13. [집계] 대여 횟수 기준 인기 도서 3위까지 조회 (동률은 같은 순위)
SELECT ranking, title, rental_count
FROM (
    SELECT b.title, COUNT(r.id) AS rental_count,
           RANK() OVER (ORDER BY COUNT(r.id) DESC) AS ranking
    FROM book b
    INNER JOIN rental r ON r.book_id = b.id
    GROUP BY b.id, b.title
) ranked
WHERE ranking <= 3
ORDER BY ranking, title;

-- Q14. [서브쿼리] 대여 기록이 한 번도 없는 회원 조회
SELECT id, name, email, joined_at
FROM member
WHERE id NOT IN (SELECT member_id FROM rental)
ORDER BY id;

-- Q15. [서브쿼리] 전체 도서 평균 가격보다 비싼 도서 조회
SELECT id, title, price
FROM book
WHERE price > (SELECT AVG(price) FROM book)
ORDER BY price DESC, id;

-- Q16. [UPDATE] 반납 예정일이 지난 미반납 대여를 연체(OVERDUE) 상태로 변경
SELECT id, member_id, book_id, due_date, status
FROM rental
WHERE returned_at IS NULL AND due_date < '2026-10-13';

UPDATE rental
SET status = 'OVERDUE'
WHERE returned_at IS NULL
  AND due_date < '2026-10-13';

SELECT id, member_id, book_id, due_date, status
FROM rental
WHERE status = 'OVERDUE';

-- Q17. [DELETE] 2025년 이전에 가입했고 대여 기록이 없는 휴면 회원 삭제
SELECT id, name, joined_at
FROM member
WHERE joined_at < '2025-01-01'
  AND id NOT IN (SELECT member_id FROM rental);

DELETE FROM member
WHERE joined_at < '2025-01-01'
  AND id NOT IN (SELECT member_id FROM rental);

SELECT COUNT(*) AS member_count
FROM member;

-- Q18. [인덱스] 회원별 대여 조회를 위한 rental.member_id 인덱스 생성
-- 이유: FK 컬럼은 조인·회원별 조회에 자주 쓰이는데 SQLite는 FK에 인덱스를 자동으로 만들지 않는다
-- SQLite 전용: EXPLAIN QUERY PLAN으로 실행 계획 확인
EXPLAIN QUERY PLAN
SELECT * FROM rental WHERE member_id = 1;

CREATE INDEX idx_rental_member_id ON rental (member_id);

EXPLAIN QUERY PLAN
SELECT * FROM rental WHERE member_id = 1;
