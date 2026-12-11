/* =====================================================================
   LIBRARY MANAGEMENT SYSTEM  -  MySQL Individual Project
   Student : Shaik Neelufar
   Requires: MySQL 8.0.16 or higher (CHECK constraints, CTEs, EXPLAIN ANALYZE)
   How to run: open in MySQL Workbench -> run the WHOLE script (Ctrl+Shift+Enter)
               OR run it section by section to take screenshots.
   NOTE: Section 10 (demos) changes data, so take report screenshots first.
   ===================================================================== */

DROP DATABASE IF EXISTS library_db;
CREATE DATABASE library_db;
USE library_db;

/* =====================================================================
   SECTION 1 : DATABASE SCHEMA (CREATE TABLE)
   ===================================================================== */

-- 1. Categories (e.g. Fiction, Science)
CREATE TABLE categories (
    category_id    INT AUTO_INCREMENT PRIMARY KEY,
    category_name  VARCHAR(50)  NOT NULL UNIQUE,
    description    VARCHAR(150)
) ENGINE=InnoDB;

-- 2. Publishers
CREATE TABLE publishers (
    publisher_id    INT AUTO_INCREMENT PRIMARY KEY,
    publisher_name  VARCHAR(100) NOT NULL UNIQUE,
    city            VARCHAR(50),
    phone           VARCHAR(15)
) ENGINE=InnoDB;

-- 3. Authors
CREATE TABLE authors (
    author_id   INT AUTO_INCREMENT PRIMARY KEY,
    first_name  VARCHAR(50) NOT NULL,
    last_name   VARCHAR(50) NOT NULL,
    country     VARCHAR(50) NOT NULL DEFAULT 'India'
) ENGINE=InnoDB;

-- 4. Books (each book has ONE category and ONE publisher)
CREATE TABLE books (
    book_id           INT AUTO_INCREMENT PRIMARY KEY,
    title             VARCHAR(150)  NOT NULL,
    isbn              VARCHAR(20)   NOT NULL UNIQUE,
    category_id       INT           NOT NULL,
    publisher_id      INT           NOT NULL,
    publication_year  INT,
    price             DECIMAL(8,2)  NOT NULL,
    total_copies      INT           NOT NULL DEFAULT 1,
    available_copies  INT           NOT NULL DEFAULT 1,
    CONSTRAINT fk_books_category  FOREIGN KEY (category_id)  REFERENCES categories(category_id) ON UPDATE CASCADE,
    CONSTRAINT fk_books_publisher FOREIGN KEY (publisher_id) REFERENCES publishers(publisher_id) ON UPDATE CASCADE,
    CONSTRAINT chk_books_price    CHECK (price > 0),
    CONSTRAINT chk_books_total    CHECK (total_copies >= 1),
    CONSTRAINT chk_books_avail    CHECK (available_copies >= 0 AND available_copies <= total_copies)
) ENGINE=InnoDB;

-- 5. Book_Authors (junction table: MANY-TO-MANY between books and authors)
CREATE TABLE book_authors (
    book_id    INT NOT NULL,
    author_id  INT NOT NULL,
    PRIMARY KEY (book_id, author_id),
    CONSTRAINT fk_ba_book   FOREIGN KEY (book_id)   REFERENCES books(book_id)     ON DELETE CASCADE,
    CONSTRAINT fk_ba_author FOREIGN KEY (author_id) REFERENCES authors(author_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 6. Members (referred_by is a self-reference, used for SELF JOIN)
CREATE TABLE members (
    member_id          INT AUTO_INCREMENT PRIMARY KEY,
    full_name          VARCHAR(100) NOT NULL,
    email              VARCHAR(100) NOT NULL UNIQUE,
    phone              VARCHAR(15)  NOT NULL,
    address            VARCHAR(150),
    join_date          DATE         NOT NULL DEFAULT (CURRENT_DATE),
    membership_status  ENUM('Active','Suspended','Expired') NOT NULL DEFAULT 'Active',
    referred_by        INT NULL,
    CONSTRAINT fk_members_referrer FOREIGN KEY (referred_by) REFERENCES members(member_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- 7. Book_Issues (one row each time a member borrows a book)
CREATE TABLE book_issues (
    issue_id    INT AUTO_INCREMENT PRIMARY KEY,
    book_id     INT  NOT NULL,
    member_id   INT  NOT NULL,
    issue_date  DATE NOT NULL DEFAULT (CURRENT_DATE),
    due_date    DATE NOT NULL,
    status      ENUM('Issued','Returned') NOT NULL DEFAULT 'Issued',
    CONSTRAINT fk_issue_book   FOREIGN KEY (book_id)   REFERENCES books(book_id),
    CONSTRAINT fk_issue_member FOREIGN KEY (member_id) REFERENCES members(member_id),
    CONSTRAINT chk_issue_dates CHECK (due_date >= issue_date)
) ENGINE=InnoDB;

-- 8. Book_Returns (ONE-TO-ONE with book_issues: an issue can be returned only once)
CREATE TABLE book_returns (
    return_id         INT AUTO_INCREMENT PRIMARY KEY,
    issue_id          INT  NOT NULL UNIQUE,
    return_date       DATE NOT NULL DEFAULT (CURRENT_DATE),
    condition_status  ENUM('Good','Damaged','Lost') NOT NULL DEFAULT 'Good',
    CONSTRAINT fk_return_issue FOREIGN KEY (issue_id) REFERENCES book_issues(issue_id)
) ENGINE=InnoDB;

-- 9. Fines (ONE-TO-ONE with book_issues: a late issue gets at most one fine)
CREATE TABLE fines (
    fine_id      INT AUTO_INCREMENT PRIMARY KEY,
    issue_id     INT NOT NULL UNIQUE,
    fine_amount  DECIMAL(8,2) NOT NULL,
    fine_status  ENUM('Unpaid','Paid') NOT NULL DEFAULT 'Unpaid',
    fine_date    DATE NOT NULL,
    paid_date    DATE NULL,
    CONSTRAINT fk_fine_issue FOREIGN KEY (issue_id) REFERENCES book_issues(issue_id),
    CONSTRAINT chk_fine_amount CHECK (fine_amount >= 0),
    CONSTRAINT chk_fine_paid CHECK (fine_status = 'Unpaid' OR paid_date IS NOT NULL)
) ENGINE=InnoDB;

/* =====================================================================
   SECTION 2 : SAMPLE DATA  (simulated data)
   Library rules used: loan period = 14 days, fine = Rs. 5 per late day
   ===================================================================== */

INSERT INTO categories (category_id, category_name, description) VALUES
(1,'Fiction','Novels and story books'),
(2,'Science','Physics, biology and general science'),
(3,'Technology','Programming and computer science'),
(4,'History','Historical books and world history'),
(5,'Biography','Life stories of famous people'),
(6,'Self-Help','Personal development and finance'),
(7,'Children','Books for young readers'),
(8,'Fantasy','Fantasy and mythology');

INSERT INTO publishers (publisher_id, publisher_name, city, phone) VALUES
(1,'Penguin Random House India','Gurugram','0124-4789000'),
(2,'HarperCollins India','Noida','0120-4044800'),
(3,'Oxford University Press','New Delhi','011-23325000'),
(4,'McGraw Hill Education','Chennai','044-22201234'),
(5,'Pearson India','Bengaluru','080-41234567'),
(6,'Bloomsbury India','New Delhi','011-41022222'),
(7,'Scholastic India','Gurugram','0124-4561200'),
(8,'Westland Books','Chennai','044-24330001');

INSERT INTO authors (author_id, first_name, last_name, country) VALUES
(1,'Chetan','Bhagat','India'),
(2,'APJ','Abdul Kalam','India'),
(3,'Ruskin','Bond','India'),
(4,'J.K.','Rowling','United Kingdom'),
(5,'Yuval Noah','Harari','Israel'),
(6,'Robert','Kiyosaki','USA'),
(7,'Stephen','Hawking','United Kingdom'),
(8,'Robert','Martin','USA'),
(9,'Thomas','Cormen','USA'),
(10,'Arundhati','Roy','India'),
(11,'Amish','Tripathi','India'),
(12,'Paulo','Coelho','Brazil'),
(13,'Arun','Tiwari','India');

-- available_copies is set equal to total_copies here; it is corrected after issues are loaded
INSERT INTO books (book_id, title, isbn, category_id, publisher_id, publication_year, price, total_copies, available_copies) VALUES
(1,'Five Point Someone','978-8129104595',1,1,2004,195.00,5,5),
(2,'Wings of Fire','978-8173711466',5,8,1999,250.00,4,4),
(3,'The Blue Umbrella','978-8171676101',7,7,1980,150.00,3,3),
(4,'Harry Potter and the Philosophers Stone','978-1408855652',8,6,1997,499.00,6,6),
(5,'Sapiens','978-0099590088',4,2,2011,599.00,4,4),
(6,'Rich Dad Poor Dad','978-1612680194',6,4,1997,350.00,3,3),
(7,'A Brief History of Time','978-0553380163',2,6,1988,450.00,3,3),
(8,'Clean Code','978-0132350884',3,5,2008,700.00,3,3),
(9,'Introduction to Algorithms','978-0262033848',3,4,2009,950.00,2,2),
(10,'The God of Small Things','978-0143028574',1,1,1997,399.00,3,3),
(11,'The Immortals of Meluha','978-9380658743',8,8,2010,299.00,4,4),
(12,'The Alchemist','978-0062315007',1,2,1988,299.00,5,5);

INSERT INTO book_authors (book_id, author_id) VALUES
(1,1),(2,2),(2,13),(3,3),(4,4),(5,5),(6,6),(7,7),(8,8),(9,9),(10,10),(11,11),(12,12);

INSERT INTO members (member_id, full_name, email, phone, address, join_date, membership_status, referred_by) VALUES
(1,'Aarav Sharma','aarav.sharma@example.com','9876500001','Madhapur, Hyderabad','2025-06-10','Active',NULL),
(2,'Neha Reddy','neha.reddy@example.com','9876500002','Gachibowli, Hyderabad','2025-07-15','Active',NULL),
(3,'Imran Khan','imran.khan@example.com','9876500003','Tolichowki, Hyderabad','2025-08-01','Active',1),
(4,'Priya Nair','priya.nair@example.com','9876500004','Kondapur, Hyderabad','2025-09-12','Active',NULL),
(5,'Rohit Verma','rohit.verma@example.com','9876500005','Ameerpet, Hyderabad','2025-10-05','Active',2),
(6,'Sana Fatima','sana.fatima@example.com','9876500006','Mehdipatnam, Hyderabad','2025-11-20','Active',2),
(7,'Karthik Rao','karthik.rao@example.com','9876500007','Kukatpally, Hyderabad','2026-01-08','Active',NULL),
(8,'Ananya Iyer','ananya.iyer@example.com','9876500008','Banjara Hills, Hyderabad','2026-02-14','Active',4),
(9,'Mohammed Faisal','faisal.m@example.com','9876500009','Charminar, Hyderabad','2026-03-03','Active',3),
(10,'Divya Patel','divya.patel@example.com','9876500010','Secunderabad, Hyderabad','2026-04-18','Active',1),
(11,'Suresh Kumar','suresh.kumar@example.com','9876500011','Uppal, Hyderabad','2026-05-22','Suspended',NULL),
(12,'Lakshmi Devi','lakshmi.devi@example.com','9876500012','LB Nagar, Hyderabad','2024-01-10','Expired',NULL);

INSERT INTO book_issues (issue_id, book_id, member_id, issue_date, due_date, status) VALUES
(1, 1, 1,'2026-09-01','2026-09-15','Returned'),
(2, 4, 2,'2026-09-03','2026-09-17','Returned'),
(3, 5, 3,'2026-09-05','2026-09-19','Returned'),
(4, 8, 4,'2026-09-10','2026-09-24','Returned'),
(5, 4, 5,'2026-09-12','2026-09-26','Returned'),
(6, 2, 1,'2026-09-20','2026-10-04','Returned'),
(7, 6, 6,'2026-09-25','2026-10-09','Returned'),
(8,10, 7,'2026-10-01','2026-10-15','Returned'),
(9, 4, 8,'2026-10-05','2026-10-19','Returned'),
(10, 1, 9,'2026-10-10','2026-10-24','Returned'),
(11,11,10,'2026-10-12','2026-10-26','Issued'),   -- overdue
(12, 3, 2,'2026-10-15','2026-10-29','Issued'),   -- overdue
(13, 5,11,'2026-10-20','2026-11-03','Issued'),   -- overdue
(14, 4, 3,'2026-10-28','2026-11-11','Issued'),   -- not yet due
(15, 2, 5,'2026-11-02','2026-11-16','Issued'),   -- not yet due
(16, 1, 4,'2026-11-05','2026-11-19','Issued');   -- not yet due

INSERT INTO book_returns (return_id, issue_id, return_date, condition_status) VALUES
(1, 1,'2026-09-14','Good'),
(2, 2,'2026-09-25','Good'),
(3, 3,'2026-09-19','Good'),
(4, 4,'2026-10-02','Damaged'),
(5, 5,'2026-09-26','Good'),
(6, 6,'2026-10-04','Good'),
(7, 7,'2026-10-20','Good'),
(8, 8,'2026-10-14','Good'),
(9, 9,'2026-10-19','Good'),
(10,10,'2026-10-30','Good');

-- fine = days late x Rs.5
INSERT INTO fines (fine_id, issue_id, fine_amount, fine_status, fine_date, paid_date) VALUES
(1, 2, 40.00,'Paid','2026-09-25','2026-09-25'),
(2, 4, 40.00,'Paid','2026-10-02','2026-10-03'),
(3, 7, 55.00,'Unpaid','2026-10-20',NULL),
(4,10, 30.00,'Unpaid','2026-10-30',NULL);

-- Correct available_copies = total copies - copies currently issued
UPDATE books b
SET b.available_copies = b.total_copies -
    (SELECT COUNT(*) FROM book_issues i WHERE i.book_id = b.book_id AND i.status = 'Issued');

/* =====================================================================
   SECTION 3 : BASIC SQL QUERIES (Q1 - Q12)
   ===================================================================== */

-- Q1. SELECT + WHERE : Books priced above Rs.400 in Fiction/Fantasy/Technology
SELECT book_id, title, price FROM books
WHERE price > 400 AND category_id IN (1, 3, 8);

-- Q2. DISTINCT + ORDER BY : Countries our authors come from
SELECT DISTINCT country FROM authors ORDER BY country;

-- Q3. INSERT : Register a new member
INSERT INTO members (full_name, email, phone, address)
VALUES ('Test Member','test.member@example.com','9876500099','Hitech City, Hyderabad');

-- Q4. UPDATE : Change the phone number of that member
UPDATE members SET phone = '9876500100' WHERE email = 'test.member@example.com';

-- Q5. DELETE : Remove the test member
DELETE FROM members WHERE email = 'test.member@example.com';

-- Q6. Aggregate functions : Library stock summary
SELECT COUNT(*) AS total_titles, SUM(total_copies) AS total_copies,
       ROUND(AVG(price),2) AS avg_price, MAX(price) AS costliest, MIN(price) AS cheapest
FROM books;

-- Q7. GROUP BY + HAVING : Categories having 2 or more titles
SELECT c.category_name, COUNT(*) AS titles
FROM books b JOIN categories c ON b.category_id = c.category_id
GROUP BY c.category_name
HAVING COUNT(*) >= 2;

-- Q8. String functions : Member name in capitals, email domain, masked phone
SELECT member_id, UPPER(full_name) AS name_caps, LENGTH(full_name) AS name_length,
       SUBSTRING_INDEX(email,'@',-1) AS email_domain,
       CONCAT(LEFT(phone,2),'XXXXXX',RIGHT(phone,2)) AS masked_phone
FROM members;

-- Q9. Date functions : Loan details with formatted dates
SELECT issue_id,
       DATE_FORMAT(issue_date,'%d-%b-%Y') AS issued_on,
       MONTHNAME(issue_date) AS issue_month,
       YEAR(issue_date) AS issue_year,
       DATEDIFF(due_date, issue_date) AS loan_days,
       DATE_ADD(due_date, INTERVAL 7 DAY) AS if_extended_due
FROM book_issues;

-- Q10. CASE : Current state of each loan
SELECT i.issue_id, b.title,
       CASE WHEN i.status = 'Returned'     THEN 'Returned'
            WHEN i.due_date < CURDATE()    THEN 'OVERDUE'
            ELSE 'Issued (within due date)' END AS loan_state
FROM book_issues i JOIN books b ON i.book_id = b.book_id;

-- Q11. CASE : Price band of each book
SELECT title, price,
       CASE WHEN price < 250 THEN 'Budget'
            WHEN price BETWEEN 250 AND 500 THEN 'Standard'
            ELSE 'Premium' END AS price_band
FROM books ORDER BY price;

-- Q12. Subquery (quick example) : Books costing more than the average price
SELECT title, price FROM books WHERE price > (SELECT AVG(price) FROM books);

/* =====================================================================
   SECTION 4 : JOIN OPERATIONS (J1 - J10)
   ===================================================================== */

-- J1. INNER JOIN : Books with their category and publisher
-- Output: one row per book showing category and publisher names
SELECT b.title, c.category_name, p.publisher_name
FROM books b
INNER JOIN categories c ON b.category_id = c.category_id
INNER JOIN publishers p ON b.publisher_id = p.publisher_id;

-- J2. Multiple-table JOIN (many-to-many) : Books with all their authors
-- Output: each book with author names joined in one cell (Wings of Fire shows 2 authors)
SELECT b.title, GROUP_CONCAT(CONCAT(a.first_name,' ',a.last_name) SEPARATOR ', ') AS authors
FROM books b
JOIN book_authors ba ON b.book_id = ba.book_id
JOIN authors a ON ba.author_id = a.author_id
GROUP BY b.book_id, b.title;

-- J3. LEFT JOIN : Times each book was borrowed (books never borrowed show 0)
SELECT b.title, COUNT(i.issue_id) AS times_borrowed
FROM books b LEFT JOIN book_issues i ON b.book_id = i.book_id
GROUP BY b.book_id, b.title
ORDER BY times_borrowed DESC;

-- J4. RIGHT JOIN : Members who have never borrowed a book
SELECT m.member_id, m.full_name, m.membership_status
FROM book_issues i RIGHT JOIN members m ON i.member_id = m.member_id
WHERE i.issue_id IS NULL;

-- J5. SELF JOIN : Which member referred which member
SELECT m.full_name AS new_member, r.full_name AS referred_by
FROM members m JOIN members r ON m.referred_by = r.member_id;

-- J6. Multiple-table JOIN : Books currently issued, with member and due date
SELECT i.issue_id, m.full_name, b.title, i.issue_date, i.due_date
FROM book_issues i
JOIN members m ON i.member_id = m.member_id
JOIN books b   ON i.book_id = b.book_id
WHERE i.status = 'Issued';

-- J7. Overdue list with days overdue and estimated fine (Rs.5/day)
SELECT m.full_name, m.phone, b.title, i.due_date,
       DATEDIFF(CURDATE(), i.due_date) AS days_overdue,
       DATEDIFF(CURDATE(), i.due_date) * 5 AS estimated_fine
FROM book_issues i
JOIN members m ON i.member_id = m.member_id
JOIN books b   ON i.book_id = b.book_id
WHERE i.status = 'Issued' AND i.due_date < CURDATE()
ORDER BY days_overdue DESC;

-- J8. Member borrowing history (LEFT JOIN keeps loans that are not yet returned)
SELECT m.full_name, b.title, i.issue_date, i.due_date, r.return_date, i.status
FROM members m
JOIN book_issues i ON m.member_id = i.member_id
JOIN books b ON i.book_id = b.book_id
LEFT JOIN book_returns r ON i.issue_id = r.issue_id
ORDER BY m.full_name, i.issue_date;

-- J9. Fines with member and book details
SELECT f.fine_id, m.full_name, b.title, f.fine_amount, f.fine_status, f.fine_date, f.paid_date
FROM fines f
JOIN book_issues i ON f.issue_id = i.issue_id
JOIN members m ON i.member_id = m.member_id
JOIN books b ON i.book_id = b.book_id;

-- J10. LEFT JOIN : Publishers and how many titles each supplies (Oxford shows 0)
SELECT p.publisher_name, COUNT(b.book_id) AS titles_supplied
FROM publishers p LEFT JOIN books b ON p.publisher_id = b.publisher_id
GROUP BY p.publisher_id, p.publisher_name
ORDER BY titles_supplied DESC;

/* =====================================================================
   SECTION 5 : SUBQUERIES (S1 - S6)
   ===================================================================== */

-- S1. Books that have never been issued
SELECT book_id, title FROM books
WHERE book_id NOT IN (SELECT book_id FROM book_issues);

-- S2. Members who borrowed more books than the average member
SELECT m.full_name, COUNT(*) AS books_borrowed
FROM members m JOIN book_issues i ON m.member_id = i.member_id
GROUP BY m.member_id, m.full_name
HAVING COUNT(*) > (SELECT AVG(cnt) FROM (SELECT COUNT(*) AS cnt FROM book_issues GROUP BY member_id) t);

-- S3. Books priced above the average price of their own category (correlated subquery)
SELECT b.title, b.price, b.category_id
FROM books b
WHERE b.price > (SELECT AVG(b2.price) FROM books b2 WHERE b2.category_id = b.category_id);

-- S4. Second-highest priced book
SELECT title, price FROM books
WHERE price = (SELECT MAX(price) FROM books WHERE price < (SELECT MAX(price) FROM books));

-- S5. Members who currently have unpaid fines
SELECT full_name, phone FROM members
WHERE member_id IN (SELECT i.member_id FROM fines f
                    JOIN book_issues i ON f.issue_id = i.issue_id
                    WHERE f.fine_status = 'Unpaid');

-- S6. The most borrowed book(s) (handles ties)
SELECT b.title, COUNT(*) AS times_borrowed
FROM books b JOIN book_issues i ON b.book_id = i.book_id
GROUP BY b.book_id, b.title
HAVING COUNT(*) = (SELECT MAX(c) FROM (SELECT COUNT(*) AS c FROM book_issues GROUP BY book_id) x);

/* =====================================================================
   SECTION 6 : VIEWS (mandatory: at least 2)
   ===================================================================== */

CREATE OR REPLACE VIEW v_available_books AS
SELECT b.book_id, b.title, c.category_name, b.available_copies, b.total_copies
FROM books b JOIN categories c ON b.category_id = c.category_id
WHERE b.available_copies > 0;

CREATE OR REPLACE VIEW v_overdue_books AS
SELECT i.issue_id, m.member_id, m.full_name, m.phone, b.title, i.issue_date, i.due_date,
       DATEDIFF(CURDATE(), i.due_date) AS days_overdue,
       DATEDIFF(CURDATE(), i.due_date) * 5 AS estimated_fine
FROM book_issues i
JOIN members m ON i.member_id = m.member_id
JOIN books b ON i.book_id = b.book_id
WHERE i.status = 'Issued' AND i.due_date < CURDATE();

CREATE OR REPLACE VIEW v_book_popularity AS
SELECT b.book_id, b.title, COUNT(i.issue_id) AS times_borrowed
FROM books b LEFT JOIN book_issues i ON b.book_id = i.book_id
GROUP BY b.book_id, b.title;

SELECT * FROM v_available_books;
SELECT * FROM v_overdue_books;

/* =====================================================================
   SECTION 7 : BUSINESS REPORTS (R1 - R6)
   ===================================================================== */

-- R1. Available books report
SELECT * FROM v_available_books ORDER BY category_name, title;

-- R2. Overdue books list
SELECT * FROM v_overdue_books ORDER BY days_overdue DESC;

-- R3. Member borrowing history summary
SELECT m.member_id, m.full_name,
       COUNT(i.issue_id) AS total_borrowed,
       COALESCE(SUM(i.status = 'Issued'),0) AS currently_holding,
       COALESCE(SUM(f.fine_amount),0) AS total_fines
FROM members m
LEFT JOIN book_issues i ON m.member_id = i.member_id
LEFT JOIN fines f ON i.issue_id = f.issue_id
GROUP BY m.member_id, m.full_name
ORDER BY total_borrowed DESC, m.full_name;

-- R4. Fine report (summary by status, then total)
SELECT fine_status, COUNT(*) AS no_of_fines, SUM(fine_amount) AS total_amount
FROM fines GROUP BY fine_status;

-- R5. Most borrowed books (Top 5)
SELECT title, times_borrowed FROM v_book_popularity
ORDER BY times_borrowed DESC LIMIT 5;

-- R6. Monthly book issue report
SELECT DATE_FORMAT(issue_date,'%Y-%m') AS issue_month, COUNT(*) AS books_issued
FROM book_issues
GROUP BY DATE_FORMAT(issue_date,'%Y-%m')
ORDER BY issue_month;

/* =====================================================================
   SECTION 8 : TRIGGERS
   ===================================================================== */
DELIMITER //

-- Trigger 1: block issuing a book that has no copies left
CREATE TRIGGER trg_before_issue
BEFORE INSERT ON book_issues
FOR EACH ROW
BEGIN
    DECLARE v_avail INT;
    SELECT available_copies INTO v_avail FROM books WHERE book_id = NEW.book_id;
    IF v_avail IS NULL OR v_avail <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No copies available for this book';
    END IF;
END//

-- Trigger 2: reduce available copies after a book is issued
CREATE TRIGGER trg_after_issue
AFTER INSERT ON book_issues
FOR EACH ROW
BEGIN
    UPDATE books SET available_copies = available_copies - 1 WHERE book_id = NEW.book_id;
END//

-- Trigger 3: on return -> add copy back, mark issue Returned, auto-create fine if late (Rs.5/day)
CREATE TRIGGER trg_after_return
AFTER INSERT ON book_returns
FOR EACH ROW
BEGIN
    DECLARE v_due  DATE;
    DECLARE v_book INT;
    DECLARE v_late INT;
    SELECT due_date, book_id INTO v_due, v_book FROM book_issues WHERE issue_id = NEW.issue_id;
    UPDATE books SET available_copies = available_copies + 1 WHERE book_id = v_book;
    UPDATE book_issues SET status = 'Returned' WHERE issue_id = NEW.issue_id;
    SET v_late = DATEDIFF(NEW.return_date, v_due);
    IF v_late > 0 THEN
        INSERT INTO fines (issue_id, fine_amount, fine_date) VALUES (NEW.issue_id, v_late * 5, NEW.return_date);
    END IF;
END//

/* =====================================================================
   SECTION 9 : STORED PROCEDURES
   ===================================================================== */

-- Procedure 1: issue a book (checks member is Active; triggers check stock)
CREATE PROCEDURE sp_issue_book(IN p_member_id INT, IN p_book_id INT, IN p_days INT)
BEGIN
    DECLARE v_status VARCHAR(20);
    SELECT membership_status INTO v_status FROM members WHERE member_id = p_member_id;
    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member not found';
    ELSEIF v_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member is not active';
    ELSE
        INSERT INTO book_issues (book_id, member_id, issue_date, due_date)
        VALUES (p_book_id, p_member_id, CURDATE(), DATE_ADD(CURDATE(), INTERVAL p_days DAY));
    END IF;
END//

-- Procedure 2: return a book (trigger trg_after_return does stock + fine)
CREATE PROCEDURE sp_return_book(IN p_issue_id INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM book_issues WHERE issue_id = p_issue_id AND status = 'Issued') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Issue not found or already returned';
    ELSE
        INSERT INTO book_returns (issue_id, return_date) VALUES (p_issue_id, CURDATE());
    END IF;
END//

-- Procedure 3: full borrowing history of one member
CREATE PROCEDURE sp_member_history(IN p_member_id INT)
BEGIN
    SELECT b.title, i.issue_date, i.due_date, r.return_date, i.status
    FROM book_issues i
    JOIN books b ON i.book_id = b.book_id
    LEFT JOIN book_returns r ON i.issue_id = r.issue_id
    WHERE i.member_id = p_member_id
    ORDER BY i.issue_date;
END//

DELIMITER ;

/* =====================================================================
   SECTION 10 : DEMOS  (run these AFTER taking report screenshots,
   because they change the data)
   ===================================================================== */

-- ---- A. TRANSACTION with COMMIT : issue a book and save it permanently
START TRANSACTION;
INSERT INTO book_issues (book_id, member_id, issue_date, due_date)
VALUES (7, 8, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 14 DAY));
COMMIT;
SELECT book_id, title, available_copies FROM books WHERE book_id = 7;   -- reduced by 1 (trigger)

-- ---- B. TRANSACTION with ROLLBACK : undo an issue
SELECT book_id, available_copies FROM books WHERE book_id = 12;         -- before
START TRANSACTION;
INSERT INTO book_issues (book_id, member_id, issue_date, due_date)
VALUES (12, 6, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 14 DAY));
SELECT book_id, available_copies FROM books WHERE book_id = 12;         -- inside transaction (reduced)
ROLLBACK;
SELECT book_id, available_copies FROM books WHERE book_id = 12;         -- after rollback (restored)

-- ---- C. TRANSACTION with ROLLBACK : accidental delete undone
START TRANSACTION;
DELETE FROM fines WHERE fine_status = 'Paid';
SELECT COUNT(*) AS fines_inside_transaction FROM fines;
ROLLBACK;
SELECT COUNT(*) AS fines_after_rollback FROM fines;

-- ---- D. Procedures in action
CALL sp_issue_book(9, 9, 14);        -- issue 'Introduction to Algorithms' to Faisal
CALL sp_member_history(1);           -- Aarav's history
CALL sp_return_book(12);             -- returned late -> trigger auto-creates a fine
SELECT * FROM fines ORDER BY fine_id DESC LIMIT 1;

-- ---- E. Trigger error demo (member 11 is Suspended; this should FAIL with a message)
-- CALL sp_issue_book(11, 1, 14);

/* =====================================================================
   SECTION 11 : INDEX CREATION AND PERFORMANCE COMPARISON
   ===================================================================== */

-- Build a 50,000-row test table so the difference is visible
CREATE TABLE perf_test (
    id INT AUTO_INCREMENT PRIMARY KEY,
    member_code VARCHAR(20),
    note VARCHAR(50)
);
SET SESSION cte_max_recursion_depth = 100000;
INSERT INTO perf_test (member_code, note)
WITH RECURSIVE seq AS (
    SELECT 1 AS n UNION ALL SELECT n + 1 FROM seq WHERE n < 50000
)
SELECT CONCAT('MEM', LPAD(n, 6, '0')), 'test row' FROM seq;

-- BEFORE index : full table scan (type = ALL, ~50,000 rows examined)
EXPLAIN SELECT * FROM perf_test WHERE member_code = 'MEM049999';
EXPLAIN ANALYZE SELECT * FROM perf_test WHERE member_code = 'MEM049999';

CREATE INDEX idx_perf_member_code ON perf_test(member_code);

-- AFTER index : index lookup (type = ref, 1 row examined)
EXPLAIN SELECT * FROM perf_test WHERE member_code = 'MEM049999';
EXPLAIN ANALYZE SELECT * FROM perf_test WHERE member_code = 'MEM049999';

-- Real indexes useful for the library system
CREATE INDEX idx_books_title      ON books(title);
CREATE INDEX idx_members_name     ON members(full_name);
CREATE INDEX idx_issues_due_date  ON book_issues(due_date);
SHOW INDEX FROM book_issues;

DROP TABLE perf_test;   -- clean up

-- END OF SCRIPT
