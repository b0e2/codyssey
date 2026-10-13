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
