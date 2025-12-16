-- ============================================
-- SQL ЗАПРОСЫ ДЛЯ БАЗЫ ДАННЫХ КНИЖНОГО МАГАЗИНА
-- ============================================

-- ============================================
-- ЗАПРОС 1: Получение списка клиентов с указанием количества заказов и общей суммы покупок
-- Многотабличный запрос (customers, orders)
-- ============================================

SELECT 
    c.customer_id,
    c.first_name || ' ' || c.last_name AS full_name,
    c.customer_type,
    c.email,
    COUNT(o.order_id) AS total_orders,
    COALESCE(SUM(o.total_amount), 0) AS total_purchases
FROM 
    customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
GROUP BY 
    c.customer_id, c.first_name, c.last_name, c.customer_type, c.email
ORDER BY 
    total_purchases DESC, total_orders DESC;

-- ============================================
-- ЗАПРОС 2: Вывод списка книг с указанием автора, жанра, издательства и цены
-- Многотабличный запрос (books, authors, genres, publishers)
-- ============================================

SELECT 
    b.book_id,
    b.title,
    a.first_name || ' ' || a.last_name AS author_name,
    g.genre_name,
    p.publisher_name,
    b.price,
    b.publication_year,
    b.isbn
FROM 
    books b
    INNER JOIN authors a ON b.author_id = a.author_id
    INNER JOIN genres g ON b.genre_id = g.genre_id
    INNER JOIN publishers p ON b.publisher_id = p.publisher_id
ORDER BY 
    b.title;

-- ============================================
-- ЗАПРОС 3: Вывод списка заказов клиентов за заданный интервал дат с указанием общей стоимости
-- Многотабличный запрос (orders, customers, order_items)
-- ============================================

SELECT 
    o.order_id,
    o.order_date,
    c.first_name || ' ' || c.last_name AS customer_name,
    c.email AS customer_email,
    o.status,
    o.total_amount,
    COUNT(oi.order_item_id) AS items_count
FROM 
    orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    LEFT JOIN order_items oi ON o.order_id = oi.order_id
WHERE 
    o.order_date BETWEEN '2024-02-01' AND '2024-02-28'
GROUP BY 
    o.order_id, o.order_date, c.first_name, c.last_name, c.email, o.status, o.total_amount
ORDER BY 
    o.order_date DESC, o.order_id;

-- ============================================
-- ЗАПРОС 4: Определение общей стоимости продаж за заданный интервал дат
-- Многотабличный запрос (orders, order_items)
-- ============================================

SELECT 
    SUM(o.total_amount) AS total_sales_amount,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(oi.order_item_id) AS total_items_sold,
    AVG(o.total_amount) AS average_order_amount
FROM 
    orders o
    LEFT JOIN order_items oi ON o.order_id = oi.order_id
WHERE 
    o.order_date BETWEEN '2024-01-01' AND '2024-03-31'
    AND o.status = 'выполнен';

-- ============================================
-- ЗАПРОС 5: Определение общей стоимости заказов заданного клиента
-- Многотабличный запрос (customers, orders, order_items)
-- ============================================

SELECT 
    c.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    COUNT(o.order_id) AS orders_count,
    SUM(o.total_amount) AS total_spent,
    AVG(o.total_amount) AS average_order_amount
FROM 
    customers c
    INNER JOIN orders o ON c.customer_id = o.customer_id
WHERE 
    c.customer_id = 1  -- Заменить на нужный ID клиента
GROUP BY 
    c.customer_id, c.first_name, c.last_name;

-- ============================================
-- ЗАПРОС 6: Определение книги, имеющей максимальную цену, из заданного жанра
-- Многотабличный запрос (books, genres, authors)
-- ============================================

SELECT 
    b.book_id,
    b.title,
    a.first_name || ' ' || a.last_name AS author_name,
    g.genre_name,
    b.price,
    b.isbn
FROM 
    books b
    INNER JOIN genres g ON b.genre_id = g.genre_id
    INNER JOIN authors a ON b.author_id = a.author_id
WHERE 
    g.genre_name = 'Классика'  -- Заменить на нужный жанр
    AND b.price = (
        SELECT MAX(price) 
        FROM books b2 
        WHERE b2.genre_id = b.genre_id
    )
ORDER BY 
    b.price DESC;

-- ============================================
-- ЗАПРОС 7: Определение количества проданных экземпляров заданной книги за заданный интервал дат
-- Многотабличный запрос (books, order_items, orders)
-- ============================================

SELECT 
    b.book_id,
    b.title,
    a.first_name || ' ' || a.last_name AS author_name,
    SUM(oi.quantity) AS total_sold,
    SUM(oi.subtotal) AS total_revenue
FROM 
    books b
    INNER JOIN authors a ON b.author_id = a.author_id
    INNER JOIN order_items oi ON b.book_id = oi.book_id
    INNER JOIN orders o ON oi.order_id = o.order_id
WHERE 
    b.book_id = 1  -- Заменить на нужный ID книги
    AND o.order_date BETWEEN '2024-01-01' AND '2024-03-31'
    AND o.status = 'выполнен'
GROUP BY 
    b.book_id, b.title, a.first_name, a.last_name;

-- ============================================
-- ЗАПРОС 8: Определение поставщика, от которого было получено наибольшее количество книг за заданный интервал дат
-- Многотабличный запрос (suppliers, supplies, supply_items)
-- ============================================

SELECT 
    s.supplier_id,
    s.supplier_name,
    s.contact_person,
    COUNT(DISTINCT su.supply_id) AS supplies_count,
    SUM(si.quantity) AS total_books_received,
    SUM(su.total_amount) AS total_supply_amount
FROM 
    suppliers s
    INNER JOIN supplies su ON s.supplier_id = su.supplier_id
    INNER JOIN supply_items si ON su.supply_id = si.supply_id
WHERE 
    su.supply_date BETWEEN '2024-01-01' AND '2024-03-31'
GROUP BY 
    s.supplier_id, s.supplier_name, s.contact_person
ORDER BY 
    total_books_received DESC
LIMIT 1;

-- ============================================
-- ЗАПРОС 9: Вывод списка книг, которые отсутствуют на складе (количество = 0)
-- Многотабличный запрос (books, warehouse, authors)
-- ============================================

SELECT 
    b.book_id,
    b.title,
    a.first_name || ' ' || a.last_name AS author_name,
    g.genre_name,
    b.price,
    w.quantity,
    w.last_restock_date
FROM 
    books b
    INNER JOIN authors a ON b.author_id = a.author_id
    INNER JOIN genres g ON b.genre_id = g.genre_id
    LEFT JOIN warehouse w ON b.book_id = w.book_id
WHERE 
    w.quantity = 0 OR w.quantity IS NULL
ORDER BY 
    b.title;

-- ============================================
-- ЗАПРОС 10: Определение среднего количества книг в заказе за заданный интервал дат
-- Многотабличный запрос (orders, order_items)
-- ============================================

SELECT 
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(oi.quantity) AS total_books,
    ROUND(AVG(order_books.books_per_order), 2) AS average_books_per_order
FROM 
    orders o
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    INNER JOIN (
        SELECT 
            order_id, 
            SUM(quantity) AS books_per_order
        FROM 
            order_items
        GROUP BY 
            order_id
    ) AS order_books ON o.order_id = order_books.order_id
WHERE 
    o.order_date BETWEEN '2024-01-01' AND '2024-03-31';

-- ============================================
-- ДОПОЛНИТЕЛЬНЫЕ ЗАПРОСЫ
-- ============================================

-- ЗАПРОС 11: Топ-5 самых продаваемых книг
-- Многотабличный запрос (books, order_items, orders, authors)

SELECT 
    b.book_id,
    b.title,
    a.first_name || ' ' || a.last_name AS author_name,
    SUM(oi.quantity) AS total_sold,
    SUM(oi.subtotal) AS total_revenue
FROM 
    books b
    INNER JOIN authors a ON b.author_id = a.author_id
    INNER JOIN order_items oi ON b.book_id = oi.book_id
    INNER JOIN orders o ON oi.order_id = o.order_id
WHERE 
    o.status = 'выполнен'
GROUP BY 
    b.book_id, b.title, a.first_name, a.last_name
ORDER BY 
    total_sold DESC
LIMIT 5;

-- ЗАПРОС 12: Детальная информация о заказе с составом
-- Многотабличный запрос (orders, customers, order_items, books, authors)

SELECT 
    o.order_id,
    o.order_date,
    o.status,
    c.first_name || ' ' || c.last_name AS customer_name,
    c.email,
    b.title AS book_title,
    a.first_name || ' ' || a.last_name AS author_name,
    oi.quantity,
    oi.price,
    oi.subtotal,
    o.total_amount AS order_total
FROM 
    orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    INNER JOIN books b ON oi.book_id = b.book_id
    INNER JOIN authors a ON b.author_id = a.author_id
WHERE 
    o.order_id = 1  -- Заменить на нужный ID заказа
ORDER BY 
    oi.order_item_id;

