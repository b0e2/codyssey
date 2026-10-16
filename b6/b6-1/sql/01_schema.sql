-- SQLite 전용: FK 검사는 연결마다 기본으로 꺼져 있다
PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS rental;
DROP TABLE IF EXISTS book;
DROP TABLE IF EXISTS member;
DROP TABLE IF EXISTS category;

CREATE TABLE category (
    id   INTEGER PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE book (
    id             INTEGER PRIMARY KEY,
    category_id    INTEGER NOT NULL,
    title          VARCHAR(200) NOT NULL,
    author         VARCHAR(100) NOT NULL,
    published_year INTEGER,
    price          INTEGER NOT NULL CHECK (price >= 0),
    FOREIGN KEY (category_id) REFERENCES category (id)
);

CREATE TABLE member (
    id        INTEGER PRIMARY KEY,
    name      VARCHAR(50) NOT NULL,
    email     VARCHAR(100) NOT NULL UNIQUE,
    phone     VARCHAR(20),
    joined_at DATE NOT NULL
);

CREATE TABLE rental (
    id          INTEGER PRIMARY KEY,
    member_id   INTEGER NOT NULL,
    book_id     INTEGER NOT NULL,
    rented_at   DATE NOT NULL,
    due_date    DATE NOT NULL,
    returned_at DATE,
    status      VARCHAR(10) NOT NULL DEFAULT 'RENTED'
                CHECK (status IN ('RENTED', 'RETURNED', 'OVERDUE')),
    late_fee    INTEGER NOT NULL DEFAULT 0 CHECK (late_fee >= 0),
    FOREIGN KEY (member_id) REFERENCES member (id),
    FOREIGN KEY (book_id) REFERENCES book (id),
    CHECK (due_date >= rented_at),
    CHECK (returned_at IS NULL OR returned_at >= rented_at)
);
