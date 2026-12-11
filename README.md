# library-managment-system--MYSQL-Project
# Library Management System (MySQL)

A MySQL database project that manages books, members, issues, returns and fines for a library.

## Features
- 9 normalized tables with primary keys, foreign keys and CHECK constraints
- Sample data for books, authors, members, issues, returns and fines
- 30+ queries using joins (inner, left, right, self), subqueries, CASE, aggregate and date functions
- 3 views, 3 triggers (stock update and automatic fine) and 3 stored procedures
- Transactions with COMMIT and ROLLBACK
- Index creation with EXPLAIN ANALYZE performance comparison
- Business reports: available books, overdue books, fines and most borrowed books

## How to run
Requires MySQL 8.0.16 or higher.
1. Open `library_management.sql` in MySQL Workbench.
2. Run the whole script (Ctrl+Shift+Enter).
3. The script creates the database `library_db` and loads the sample data.

## Author
Shaik Neelufar
