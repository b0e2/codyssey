-- 같은 요구를 JOIN과 서브쿼리로 각각 조회
-- 요구: IT 카테고리 도서를 한 번이라도 빌린 회원

-- SQLite 전용: FK 검사는 연결마다 기본으로 꺼져 있다
PRAGMA foreign_keys = ON;

-- 1. JOIN: 테이블을 이어 붙인 뒤 조건으로 거른다
SELECT DISTINCT m.id, m.name
FROM member m
INNER JOIN rental r ON r.member_id = m.id
INNER JOIN book b ON b.id = r.book_id
INNER JOIN category c ON c.id = b.category_id
WHERE c.name = 'IT'
ORDER BY m.id;

-- 2. 서브쿼리: 안쪽 쿼리로 회원 id 목록을 만들고 바깥에서 거른다
SELECT m.id, m.name
FROM member m
WHERE m.id IN (
    SELECT r.member_id
    FROM rental r
    WHERE r.book_id IN (
        SELECT b.id
        FROM book b
        WHERE b.category_id = (SELECT id FROM category WHERE name = 'IT')
    )
)
ORDER BY m.id;

-- 3. 차이: JOIN은 대여 건마다 행이 생겨 DISTINCT 없이는 회원이 중복된다
SELECT m.id, m.name, COUNT(*) AS joined_rows
FROM member m
INNER JOIN rental r ON r.member_id = m.id
INNER JOIN book b ON b.id = r.book_id
INNER JOIN category c ON c.id = b.category_id
WHERE c.name = 'IT'
GROUP BY m.id, m.name
HAVING COUNT(*) > 1;

-- 4. 차이: JOIN은 연결된 테이블의 컬럼(빌린 도서 제목)도 함께 조회할 수 있다
SELECT m.name, b.title, r.rented_at
FROM member m
INNER JOIN rental r ON r.member_id = m.id
INNER JOIN book b ON b.id = r.book_id
INNER JOIN category c ON c.id = b.category_id
WHERE c.name = 'IT'
ORDER BY m.id, r.rented_at;
