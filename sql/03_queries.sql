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
