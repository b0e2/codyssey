-- 도서 대여 핵심 지표 3개
-- 기준일: 2026-10-13

-- SQLite 전용: FK 검사는 연결마다 기본으로 꺼져 있다
PRAGMA foreign_keys = ON;

-- 지표 1. 월별 대여 건수와 이용 회원 수 추이
-- SQLite 전용: strftime('%Y-%m', 날짜)로 연-월 추출
SELECT strftime('%Y-%m', rented_at) AS month,
       COUNT(*) AS rental_count,
       COUNT(DISTINCT member_id) AS active_members
FROM rental
GROUP BY month
ORDER BY month;

-- 지표 2. 카테고리별 대여 건수와 전체 대비 비중(%)
SELECT c.name AS category,
       COUNT(r.id) AS rental_count,
       ROUND(100.0 * COUNT(r.id) / (SELECT COUNT(*) FROM rental), 1) AS share_pct
FROM category c
LEFT JOIN book b ON b.category_id = c.id
LEFT JOIN rental r ON r.book_id = b.id
GROUP BY c.id, c.name
ORDER BY rental_count DESC, c.id;

-- 지표 3. 회원별 연체율 (연체 반납 + 반납 예정일이 지난 미반납) / 전체 대여
SELECT name, rental_count, overdue_count,
       ROUND(100.0 * overdue_count / rental_count, 1) AS overdue_rate_pct
FROM (
    SELECT m.id, m.name,
           COUNT(r.id) AS rental_count,
           SUM(CASE
                   WHEN r.late_fee > 0 THEN 1
                   WHEN r.returned_at IS NULL AND r.due_date < '2026-10-13' THEN 1
                   ELSE 0
               END) AS overdue_count
    FROM member m
    INNER JOIN rental r ON r.member_id = m.id
    GROUP BY m.id, m.name
) member_stats
ORDER BY overdue_rate_pct DESC, rental_count DESC, id;
