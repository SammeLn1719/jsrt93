-- ============================================
-- Создание базы данных книжного магазина
-- ============================================

-- Примечание: При использовании Docker база данных уже создана через POSTGRES_DB
-- Если запускаете вручную, раскомментируйте следующие строки:
-- CREATE DATABASE bookstore
--     WITH 
--     OWNER = postgres
--     ENCODING = 'UTF8'
--     LC_COLLATE = 'ru_RU.UTF-8'
--     LC_CTYPE = 'ru_RU.UTF-8'
--     TEMPLATE = template0;
-- \c bookstore

-- ============================================
-- Создание таблиц
-- ============================================

-- Таблица: Авторы
CREATE TABLE authors (
    author_id SERIAL PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    birth_date DATE,
    country VARCHAR(100)
);

-- Таблица: Жанры
CREATE TABLE genres (
    genre_id SERIAL PRIMARY KEY,
    genre_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);

-- Таблица: Издательства
CREATE TABLE publishers (
    publisher_id SERIAL PRIMARY KEY,
    publisher_name VARCHAR(255) NOT NULL UNIQUE,
    address VARCHAR(500),
    phone VARCHAR(20),
    email VARCHAR(255)
);

-- Таблица: Книги
CREATE TABLE books (
    book_id SERIAL PRIMARY KEY,
    title VARCHAR(500) NOT NULL,
    author_id INTEGER NOT NULL,
    genre_id INTEGER NOT NULL,
    publisher_id INTEGER NOT NULL,
    isbn VARCHAR(20) UNIQUE,
    price DECIMAL(10,2) NOT NULL CHECK (price > 0),
    publication_year INTEGER CHECK (publication_year > 1800 AND publication_year < 2100),
    pages INTEGER CHECK (pages > 0),
    image_url VARCHAR(1000),
    CONSTRAINT fk_books_author FOREIGN KEY (author_id) 
        REFERENCES authors(author_id) ON DELETE RESTRICT,
    CONSTRAINT fk_books_genre FOREIGN KEY (genre_id) 
        REFERENCES genres(genre_id) ON DELETE RESTRICT,
    CONSTRAINT fk_books_publisher FOREIGN KEY (publisher_id) 
        REFERENCES publishers(publisher_id) ON DELETE RESTRICT
);

-- Таблица: Клиенты
CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) UNIQUE,
    phone VARCHAR(20),
    customer_type VARCHAR(20) NOT NULL CHECK (customer_type IN ('физическое лицо', 'юридическое лицо')),
    company_name VARCHAR(255),
    registration_date DATE NOT NULL DEFAULT CURRENT_DATE
);

-- Таблица: Поставщики
CREATE TABLE suppliers (
    supplier_id SERIAL PRIMARY KEY,
    supplier_name VARCHAR(255) NOT NULL UNIQUE,
    contact_person VARCHAR(255),
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(255)
);

-- Таблица: Склад
CREATE TABLE warehouse (
    warehouse_id SERIAL PRIMARY KEY,
    book_id INTEGER NOT NULL UNIQUE,
    quantity INTEGER NOT NULL CHECK (quantity >= 0),
    last_restock_date DATE,
    CONSTRAINT fk_warehouse_book FOREIGN KEY (book_id) 
        REFERENCES books(book_id) ON DELETE RESTRICT
);

-- Таблица: Заказы
CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INTEGER NOT NULL,
    order_date DATE NOT NULL DEFAULT CURRENT_DATE,
    status VARCHAR(20) NOT NULL CHECK (status IN ('новый', 'в обработке', 'выполнен', 'отменен')),
    total_amount DECIMAL(10,2) NOT NULL CHECK (total_amount >= 0),
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) 
        REFERENCES customers(customer_id) ON DELETE RESTRICT
);

-- Таблица: Состав заказов
CREATE TABLE order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id INTEGER NOT NULL,
    book_id INTEGER NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    price DECIMAL(10,2) NOT NULL CHECK (price > 0),
    subtotal DECIMAL(10,2) NOT NULL CHECK (subtotal >= 0),
    CONSTRAINT fk_order_items_order FOREIGN KEY (order_id) 
        REFERENCES orders(order_id) ON DELETE RESTRICT,
    CONSTRAINT fk_order_items_book FOREIGN KEY (book_id) 
        REFERENCES books(book_id) ON DELETE RESTRICT
);

-- Таблица: Поставки
CREATE TABLE supplies (
    supply_id SERIAL PRIMARY KEY,
    supplier_id INTEGER NOT NULL,
    supply_date DATE NOT NULL DEFAULT CURRENT_DATE,
    total_amount DECIMAL(10,2) NOT NULL CHECK (total_amount >= 0),
    CONSTRAINT fk_supplies_supplier FOREIGN KEY (supplier_id) 
        REFERENCES suppliers(supplier_id) ON DELETE RESTRICT
);

-- Таблица: Состав поставок
CREATE TABLE supply_items (
    supply_item_id SERIAL PRIMARY KEY,
    supply_id INTEGER NOT NULL,
    book_id INTEGER NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    price DECIMAL(10,2) NOT NULL CHECK (price > 0),
    subtotal DECIMAL(10,2) NOT NULL CHECK (subtotal >= 0),
    CONSTRAINT fk_supply_items_supply FOREIGN KEY (supply_id) 
        REFERENCES supplies(supply_id) ON DELETE RESTRICT,
    CONSTRAINT fk_supply_items_book FOREIGN KEY (book_id) 
        REFERENCES books(book_id) ON DELETE RESTRICT
);

-- Таблица: Журнал аудита
CREATE TABLE audit_log (
    audit_id SERIAL PRIMARY KEY,
    table_name VARCHAR(100) NOT NULL,
    operation VARCHAR(20) NOT NULL CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE')),
    record_id INTEGER,
    user_name VARCHAR(100) NOT NULL,
    operation_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    old_values JSONB,
    new_values JSONB
);

-- ============================================
-- Создание индексов для оптимизации
-- ============================================

CREATE INDEX idx_books_author ON books(author_id);
CREATE INDEX idx_books_genre ON books(genre_id);
CREATE INDEX idx_books_publisher ON books(publisher_id);
CREATE INDEX idx_orders_customer ON orders(customer_id);
CREATE INDEX idx_orders_date ON orders(order_date);
CREATE INDEX idx_order_items_order ON order_items(order_id);
CREATE INDEX idx_order_items_book ON order_items(book_id);
CREATE INDEX idx_warehouse_book ON warehouse(book_id);
CREATE INDEX idx_supplies_supplier ON supplies(supplier_id);
CREATE INDEX idx_supplies_date ON supplies(supply_date);
CREATE INDEX idx_supply_items_supply ON supply_items(supply_id);
CREATE INDEX idx_supply_items_book ON supply_items(book_id);
CREATE INDEX idx_audit_log_table ON audit_log(table_name);
CREATE INDEX idx_audit_log_date ON audit_log(operation_date);

-- ============================================
-- Заполнение тестовыми данными
-- ============================================

-- Вставка авторов
INSERT INTO authors (first_name, last_name, birth_date, country) VALUES
('Лев', 'Толстой', '1828-09-09', 'Россия'),
('Фёдор', 'Достоевский', '1821-11-11', 'Россия'),
('Александр', 'Пушкин', '1799-06-06', 'Россия'),
('Антон', 'Чехов', '1860-01-29', 'Россия'),
('Джордж', 'Оруэлл', '1903-06-25', 'Великобритания'),
('Рэй', 'Брэдбери', '1920-08-22', 'США'),
('Стивен', 'Кинг', '1947-09-21', 'США'),
('Джоан', 'Роулинг', '1965-07-31', 'Великобритания'),
('Джеймс', 'Клир', NULL, 'США');

-- Вставка жанров
INSERT INTO genres (genre_name, description) VALUES
('Роман', 'Большое повествовательное произведение'),
('Детектив', 'Произведение о расследовании преступлений'),
('Фантастика', 'Произведения о будущем и технологиях'),
('Фэнтези', 'Произведения о магии и мифических существах'),
('Классика', 'Классические произведения литературы'),
('Ужасы', 'Произведения, вызывающие страх'),
('Драма', 'Произведения с серьезным сюжетом');

-- Вставка издательств
INSERT INTO publishers (publisher_name, address, phone, email) VALUES
('АСТ', 'Москва, ул. Правды, 24', '+7-495-123-45-67', 'info@ast.ru'),
('Эксмо', 'Москва, ул. Зорге, 1', '+7-495-234-56-78', 'info@eksmo.ru'),
('Манн, Иванов и Фербер', 'Москва, ул. Большая Дмитровка, 7', '+7-495-345-67-89', 'info@mann-ivanov-ferber.ru'),
('Альпина Паблишер', 'Москва, ул. Сретенка, 1', '+7-495-456-78-90', 'info@alpinabook.ru');

-- Вставка книг
INSERT INTO books (title, author_id, genre_id, publisher_id, isbn, price, publication_year, pages, image_url) VALUES
('Война и мир', 1, 5, 1, '978-5-17-123456-7', 1200.00, 1869, 1274, 'https://s3-goods.ozstatic.by/2000/475/146/101/101146475_0.jpg'),
('Преступление и наказание', 2, 5, 1, '978-5-17-234567-8', 450.00, 1866, 671, 'https://s5-goods.ozstatic.by/2000/218/52/1/1052218_0.jpg'),
('Евгений Онегин', 3, 5, 2, '978-5-699-345678-9', 350.00, 1833, 224, 'https://s3-goods.ozstatic.by/2000/144/17/101/101017144_0.jpg'),
('Вишневый сад', 4, 7, 2, '978-5-699-456789-0', 280.00, 1904, 96, 'https://s5-goods.ozstatic.by/2000/598/394/101/101394598_0.jpg'),
('1984', 5, 3, 3, '978-5-001-567890-1', 550.00, 1949, 328, 'https://s5-goods.ozstatic.by/2000/449/348/10/10348449_0.jpg'),
('451 градус по Фаренгейту', 6, 3, 3, '978-5-001-678901-2', 480.00, 1953, 256, 'https://s1-goods.ozstatic.by/2000/391/178/101/101178391_0.jpg'),
('Сияние', 7, 6, 1, '978-5-17-789012-3', 650.00, 1977, 447, 'https://s4-goods.ozstatic.by/2000/337/977/10/10977337_0.jpg'),
('Гарри Поттер и философский камень', 8, 4, 2, '978-5-699-890123-4', 750.00, 1997, 332, 'https://s1-goods.ozstatic.by/2000/490/102/102490_0.jpg'),
('Анна Каренина', 1, 5, 1, '978-5-17-901234-5', 680.00, 1877, 864, 'https://s4-goods.ozstatic.by/2000/146/5/101/101005146_0.jpg'),
('Идиот', 2, 5, 1, '978-5-17-012345-6', 520.00, 1869, 640, 'https://s2-goods.ozstatic.by/2000/373/93/101/101093373_0.jpg'),
('Атомные привычки', 9, 1, 3, '978-5-001-690-123-4', 890.00, 2018, 320, 'https://s3-goods.ozstatic.by/2000/45/337/101/101337045_0.jpg');

-- Вставка клиентов
INSERT INTO customers (first_name, last_name, email, phone, customer_type, company_name, registration_date) VALUES
('Иван', 'Иванов', 'ivanov@mail.ru', '+7-999-111-22-33', 'физическое лицо', NULL, '2023-01-15'),
('Петр', 'Петров', 'petrov@mail.ru', '+7-999-222-33-44', 'физическое лицо', NULL, '2023-02-20'),
('Мария', 'Сидорова', 'sidorova@mail.ru', '+7-999-333-44-55', 'физическое лицо', NULL, '2023-03-10'),
('ООО "Книголюб"', 'ООО "Книголюб"', 'knigolub@company.ru', '+7-495-111-22-33', 'юридическое лицо', 'ООО "Книголюб"', '2023-01-05'),
('ИП Смирнов', 'ИП Смирнов', 'smirnov@ip.ru', '+7-999-444-55-66', 'юридическое лицо', 'ИП Смирнов', '2023-04-01');

-- Вставка поставщиков
INSERT INTO suppliers (supplier_name, contact_person, phone, email) VALUES
('ООО "Книжный склад"', 'Сергей Волков', '+7-495-222-33-44', 'volkov@bookwarehouse.ru'),
('ИП Книжников', 'Алексей Книжников', '+7-999-555-66-77', 'knizhnikov@ip.ru'),
('ООО "Литература Плюс"', 'Елена Новикова', '+7-495-333-44-55', 'novikova@litplus.ru');

-- Вставка данных на склад
INSERT INTO warehouse (book_id, quantity, last_restock_date) VALUES
(1, 15, '2024-01-10'),
(2, 25, '2024-01-15'),
(3, 30, '2024-01-20'),
(4, 20, '2024-02-01'),
(5, 18, '2024-02-05'),
(6, 22, '2024-02-10'),
(7, 12, '2024-02-15'),
(8, 35, '2024-02-20'),
(9, 10, '2024-03-01'),
(10, 0, '2024-03-05'); -- Книга отсутствует на складе

-- Вставка заказов
INSERT INTO orders (customer_id, order_date, status, total_amount) VALUES
(1, '2024-01-20', 'выполнен', 1650.00),
(2, '2024-02-15', 'выполнен', 930.00),
(3, '2024-02-25', 'в обработке', 1200.00),
(4, '2024-03-01', 'выполнен', 2400.00),
(1, '2024-03-10', 'новый', 750.00);

-- Вставка состава заказов
INSERT INTO order_items (order_id, book_id, quantity, price, subtotal) VALUES
(1, 1, 1, 1200.00, 1200.00),
(1, 3, 1, 350.00, 350.00),
(2, 2, 1, 450.00, 450.00),
(2, 4, 1, 280.00, 280.00),
(2, 5, 1, 550.00, 550.00),
(3, 1, 1, 1200.00, 1200.00),
(4, 5, 2, 550.00, 1100.00),
(4, 6, 2, 480.00, 960.00),
(4, 7, 1, 650.00, 650.00),
(5, 8, 1, 750.00, 750.00);

-- Вставка поставок
INSERT INTO supplies (supplier_id, supply_date, total_amount) VALUES
(1, '2024-01-10', 18000.00),
(2, '2024-01-15', 11250.00),
(1, '2024-02-01', 5600.00),
(3, '2024-02-05', 9900.00),
(2, '2024-02-10', 10560.00),
(1, '2024-02-15', 7800.00),
(3, '2024-02-20', 26250.00),
(1, '2024-03-01', 6800.00);

-- Вставка состава поставок
INSERT INTO supply_items (supply_id, book_id, quantity, price, subtotal) VALUES
(1, 1, 15, 800.00, 12000.00),
(1, 2, 10, 300.00, 3000.00),
(1, 3, 5, 200.00, 1000.00),
(1, 4, 5, 200.00, 1000.00),
(2, 2, 15, 300.00, 4500.00),
(2, 3, 10, 200.00, 2000.00),
(2, 4, 10, 200.00, 2000.00),
(2, 5, 5, 350.00, 1750.00),
(3, 4, 20, 200.00, 4000.00),
(3, 5, 4, 350.00, 1400.00),
(4, 5, 10, 350.00, 3500.00),
(4, 6, 8, 320.00, 2560.00),
(4, 7, 5, 400.00, 2000.00),
(5, 6, 22, 320.00, 7040.00),
(5, 7, 8, 400.00, 3200.00),
(6, 7, 12, 400.00, 4800.00),
(6, 8, 5, 500.00, 2500.00),
(7, 8, 35, 500.00, 17500.00),
(7, 9, 10, 450.00, 4500.00),
(7, 10, 5, 350.00, 1750.00),
(8, 9, 10, 450.00, 4500.00),
(8, 10, 5, 350.00, 1750.00);

