-- FK 제약을 일부러 어겨 보고 수정 방법 확인
-- 변경은 모두 ROLLBACK으로 되돌려 샘플 데이터를 유지한다

-- SQLite 전용: FK 검사는 연결마다 기본으로 꺼져 있다
PRAGMA foreign_keys = ON;

-- 1. 없는 회원(id 99)을 참조하는 대여 입력 → 실패
-- 원인: rental.member_id가 가리킬 member 행이 없다
INSERT INTO rental (id, member_id, book_id, rented_at, due_date)
VALUES (100, 99, 1, '2026-10-13', '2026-10-27');

-- 2. 대여 기록이 있는 회원(id 1) 삭제 → 실패
-- 원인: 삭제하면 rental 행들이 없는 회원을 가리키게 된다
DELETE FROM member WHERE id = 1;

-- 3. 수정: 부모(member)를 먼저 입력한 뒤 자식(rental)을 입력
BEGIN;

INSERT INTO member (id, name, email, joined_at)
VALUES (99, '신규회원', 'new.member@example.com', '2026-10-13');

INSERT INTO rental (id, member_id, book_id, rented_at, due_date)
VALUES (100, 99, 1, '2026-10-13', '2026-10-27');

SELECT r.id, m.name, r.book_id, r.rented_at
FROM rental r
INNER JOIN member m ON m.id = r.member_id
WHERE r.id = 100;

ROLLBACK;

-- 4. 수정: 회원을 지우려면 자식(rental)을 먼저 정리한 뒤 부모를 삭제
BEGIN;

DELETE FROM rental WHERE member_id = 1;
DELETE FROM member WHERE id = 1;

SELECT COUNT(*) AS member_1_count FROM member WHERE id = 1;

ROLLBACK;

-- 5. 비교: FK 검사를 끄면 같은 잘못된 입력이 그대로 저장된다
-- SQLite 전용: PRAGMA foreign_keys, PRAGMA foreign_key_check
PRAGMA foreign_keys = OFF;

BEGIN;

INSERT INTO rental (id, member_id, book_id, rented_at, due_date)
VALUES (100, 99, 1, '2026-10-13', '2026-10-27');

PRAGMA foreign_key_check(rental);

ROLLBACK;

PRAGMA foreign_keys = ON;
