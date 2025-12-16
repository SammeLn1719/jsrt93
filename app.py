from flask import Flask, render_template, request, jsonify
import psycopg2
from psycopg2.extras import RealDictCursor
import os
from datetime import datetime

app = Flask(__name__)

# Подключение к БД
def get_db_connection():
    # Используем DATABASE_URL если доступен, иначе отдельные переменные
    database_url = os.getenv('DATABASE_URL')
    if database_url:
        conn = psycopg2.connect(database_url)
    else:
        conn = psycopg2.connect(
            host=os.getenv('POSTGRES_HOST', 'postgres'),
            database=os.getenv('POSTGRES_DB', 'bookstore'),
            user=os.getenv('POSTGRES_USER', 'postgres'),
            password=os.getenv('POSTGRES_PASSWORD', 'postgres'),
            port=os.getenv('POSTGRES_PORT', '5432')
        )
    return conn

@app.route('/')
def index():
    return render_template('index.html')

@app.route('/api/tables')
def get_tables():
    """Получить список всех таблиц"""
    try:
        conn = get_db_connection()
        cur = conn.cursor(cursor_factory=RealDictCursor)
        cur.execute("""
            SELECT table_name 
            FROM information_schema.tables 
            WHERE table_schema = 'public' 
            AND table_type = 'BASE TABLE'
            ORDER BY table_name;
        """)
        tables = cur.fetchall()
        cur.close()
        conn.close()
        return jsonify([table['table_name'] for table in tables])
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/table/<table_name>')
def get_table_data(table_name):
    """Получить данные из таблицы"""
    try:
        page = request.args.get('page', 1, type=int)
        limit = request.args.get('limit', 50, type=int)
        offset = (page - 1) * limit
        
        conn = get_db_connection()
        cur = conn.cursor(cursor_factory=RealDictCursor)
        
        # Получить общее количество записей
        cur.execute(f'SELECT COUNT(*) as count FROM {table_name}')
        total = cur.fetchone()['count']
        
        # Получить данные
        cur.execute(f'SELECT * FROM {table_name} LIMIT %s OFFSET %s', (limit, offset))
        data = cur.fetchall()
        
        # Получить названия колонок
        cur.execute(f"""
            SELECT column_name, data_type 
            FROM information_schema.columns 
            WHERE table_name = %s
            ORDER BY ordinal_position
        """, (table_name,))
        columns = cur.fetchall()
        
        cur.close()
        conn.close()
        
        return jsonify({
            'data': data,
            'columns': columns,
            'total': total,
            'page': page,
            'limit': limit,
            'pages': (total + limit - 1) // limit
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/query', methods=['POST'])
def execute_query():
    """Выполнить произвольный SQL запрос"""
    try:
        data = request.json
        query = data.get('query', '').strip()
        allow_insert = data.get('allow_insert', False)
        
        if not query:
            return jsonify({'error': 'Запрос не может быть пустым'}), 400
        
        # Безопасность: по умолчанию разрешаем только SELECT запросы
        query_upper = query.upper().strip()
        
        # Разрешаем INSERT только если явно указано allow_insert=True
        if not query_upper.startswith('SELECT'):
            if allow_insert and query_upper.startswith('INSERT'):
                # Разрешаем INSERT только для определенных таблиц
                allowed_tables = ['customers', 'books']
                query_lower = query.lower()
                if not any(table in query_lower for table in allowed_tables):
                    return jsonify({'error': f'INSERT разрешен только для таблиц: {", ".join(allowed_tables)}'}), 400
            else:
                return jsonify({'error': 'Разрешены только SELECT запросы. Для INSERT используйте предопределенные запросы.'}), 400
        
        conn = get_db_connection()
        cur = conn.cursor(cursor_factory=RealDictCursor)
        cur.execute(query)
        
        if query_upper.startswith('SELECT'):
            results = cur.fetchall()
            columns = [desc[0] for desc in cur.description] if cur.description else []
        elif query_upper.startswith('INSERT'):
            conn.commit()
            # Пытаемся получить возвращенные данные (если есть RETURNING)
            try:
                results = cur.fetchall()
                columns = [desc[0] for desc in cur.description] if cur.description else []
            except:
                results = [{'message': 'Запись успешно добавлена'}]
                columns = ['message']
        else:
            conn.commit()
            results = []
            columns = []
        
        cur.close()
        conn.close()
        
        return jsonify({
            'data': results,
            'columns': columns,
            'row_count': len(results)
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/predefined-queries')
def get_predefined_queries():
    """Получить список предопределенных запросов"""
    queries = {
        '1': {
            'name': 'Список клиентов с количеством заказов и суммой покупок',
            'query': """SELECT 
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
    total_purchases DESC, total_orders DESC;"""
        },
        '2': {
            'name': 'Список книг с автором, жанром, издательством и ценой',
            'query': """SELECT 
    b.book_id,
    b.title,
    a.first_name || ' ' || a.last_name AS author_name,
    g.genre_name,
    p.publisher_name,
    b.price,
    b.publication_year,
    b.isbn,
    b.image_url
FROM 
    books b
    INNER JOIN authors a ON b.author_id = a.author_id
    INNER JOIN genres g ON b.genre_id = g.genre_id
    INNER JOIN publishers p ON b.publisher_id = p.publisher_id
ORDER BY 
    b.title;"""
        },
        '3': {
            'name': 'Заказы клиентов за февраль 2024',
            'query': """SELECT 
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
    o.order_date DESC, o.order_id;"""
        },
        '4': {
            'name': 'Общая стоимость продаж за период',
            'query': """SELECT 
    SUM(o.total_amount) AS total_sales_amount,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(oi.order_item_id) AS total_items_sold,
    AVG(o.total_amount) AS average_order_amount
FROM 
    orders o
    LEFT JOIN order_items oi ON o.order_id = oi.order_id
WHERE 
    o.order_date BETWEEN '2024-01-01' AND '2024-03-31'
    AND o.status = 'выполнен';"""
        },
        '5': {
            'name': 'Общая стоимость заказов клиента (ID=1)',
            'query': """SELECT 
    c.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    COUNT(o.order_id) AS orders_count,
    SUM(o.total_amount) AS total_spent,
    AVG(o.total_amount) AS average_order_amount
FROM 
    customers c
    INNER JOIN orders o ON c.customer_id = o.customer_id
WHERE 
    c.customer_id = 1
GROUP BY 
    c.customer_id, c.first_name, c.last_name;"""
        },
        '6': {
            'name': 'Книга с максимальной ценой из жанра "Классика"',
            'query': """SELECT 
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
    g.genre_name = 'Классика'
    AND b.price = (
        SELECT MAX(price) 
        FROM books b2 
        WHERE b2.genre_id = b.genre_id
    )
ORDER BY 
    b.price DESC;"""
        },
        '7': {
            'name': 'Количество проданных экземпляров книги (ID=1)',
            'query': """SELECT 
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
    b.book_id = 1
    AND o.order_date BETWEEN '2024-01-01' AND '2024-03-31'
    AND o.status = 'выполнен'
GROUP BY 
    b.book_id, b.title, a.first_name, a.last_name;"""
        },
        '8': {
            'name': 'Поставщик с наибольшим количеством книг',
            'query': """SELECT 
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
LIMIT 1;"""
        },
        '9': {
            'name': 'Книги, отсутствующие на складе',
            'query': """SELECT 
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
    b.title;"""
        },
        '10': {
            'name': 'Среднее количество книг в заказе',
            'query': """SELECT 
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
    o.order_date BETWEEN '2024-01-01' AND '2024-03-31';"""
        },
        '11': {
            'name': 'Топ-5 самых продаваемых книг',
            'query': """SELECT 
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
LIMIT 5;"""
        },
        '12': {
            'name': 'Детальная информация о заказе (ID=1)',
            'query': """SELECT 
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
    o.order_id = 1
ORDER BY 
    oi.order_item_id;"""
        },
        '13': {
            'name': 'Добавить нового клиента',
            'query': """-- Пример: Добавление нового клиента
-- Замените значения на нужные перед выполнением

INSERT INTO customers (
    first_name, 
    last_name, 
    email, 
    phone, 
    customer_type, 
    company_name
) VALUES (
    'Имя',           -- Замените на имя клиента
    'Фамилия',       -- Замените на фамилию клиента
    'email@example.com',  -- Замените на email (или NULL)
    '+7-999-123-45-67',  -- Замените на телефон (или NULL)
    'физическое лицо',   -- 'физическое лицо' или 'юридическое лицо'
    NULL                  -- Название компании (только для юр. лиц, иначе NULL)
)
RETURNING customer_id, first_name, last_name, email;""",
            'type': 'insert',
            'description': 'Добавляет нового клиента в базу данных. Не забудьте изменить значения перед выполнением!'
        },
        '14': {
            'name': 'Добавить новую книгу',
            'query': """-- Пример: Добавление новой книги
-- ВАЖНО: Сначала убедитесь, что существуют author_id, genre_id, publisher_id
-- Замените значения на нужные перед выполнением

INSERT INTO books (
    title,
    author_id,      -- ID автора (проверьте в таблице authors)
    genre_id,       -- ID жанра (проверьте в таблице genres)
    publisher_id,   -- ID издательства (проверьте в таблице publishers)
    isbn,           -- ISBN книги (или NULL)
    price,
    publication_year,
    pages,
    image_url       -- Ссылка на фото обложки (или NULL)
) VALUES (
    'Название книги',  -- Замените на название
    1,                 -- Замените на ID автора
    1,                 -- Замените на ID жанра
    1,                 -- Замените на ID издательства
    '978-5-XXX-XXXXX-X',  -- Замените на ISBN (или NULL)
    500.00,           -- Замените на цену
    2024,             -- Замените на год издания
    300,              -- Замените на количество страниц
    'https://example.com/image.jpg'  -- Замените на ссылку на фото (или NULL)
)
RETURNING book_id, title, price;""",
            'type': 'insert',
            'description': 'Добавляет новую книгу в базу данных. Убедитесь, что author_id, genre_id и publisher_id существуют!'
        }
    }
    return jsonify(queries)

@app.route('/api/audit-log')
def get_audit_log():
    """Получить журнал аудита"""
    try:
        page = request.args.get('page', 1, type=int)
        limit = request.args.get('limit', 50, type=int)
        table_filter = request.args.get('table', '')
        offset = (page - 1) * limit
        
        conn = get_db_connection()
        cur = conn.cursor(cursor_factory=RealDictCursor)
        
        query = 'SELECT * FROM audit_log'
        params = []
        
        if table_filter:
            query += ' WHERE table_name = %s'
            params.append(table_filter)
        
        query += ' ORDER BY operation_date DESC LIMIT %s OFFSET %s'
        params.extend([limit, offset])
        
        cur.execute(query, params)
        data = cur.fetchall()
        
        # Получить общее количество
        count_query = 'SELECT COUNT(*) as count FROM audit_log'
        if table_filter:
            count_query += ' WHERE table_name = %s'
            cur.execute(count_query, [table_filter])
        else:
            cur.execute(count_query)
        total = cur.fetchone()['count']
        
        cur.close()
        conn.close()
        
        return jsonify({
            'data': data,
            'total': total,
            'page': page,
            'limit': limit,
            'pages': (total + limit - 1) // limit
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/roles')
def get_roles():
    """Получить список ролей"""
    try:
        conn = get_db_connection()
        cur = conn.cursor(cursor_factory=RealDictCursor)
        cur.execute("""
            SELECT 
                rolname as role_name,
                rolsuper as is_superuser,
                rolcreaterole as can_create_roles,
                rolcreatedb as can_create_db
            FROM pg_roles
            WHERE rolname NOT LIKE 'pg_%'
            ORDER BY rolname;
        """)
        roles = cur.fetchall()
        cur.close()
        conn.close()
        return jsonify(roles)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/stats')
def get_stats():
    """Получить статистику по БД"""
    try:
        conn = get_db_connection()
        cur = conn.cursor(cursor_factory=RealDictCursor)
        
        stats = {}
        
        # Количество записей в основных таблицах
        tables = ['customers', 'books', 'orders', 'authors', 'suppliers', 'warehouse']
        for table in tables:
            cur.execute(f'SELECT COUNT(*) as count FROM {table}')
            stats[table] = cur.fetchone()['count']
        
        # Общая сумма продаж
        cur.execute("""
            SELECT COALESCE(SUM(total_amount), 0) as total_sales
            FROM orders 
            WHERE status = 'выполнен'
        """)
        stats['total_sales'] = float(cur.fetchone()['total_sales'] or 0)
        
        # Количество записей в аудите
        cur.execute('SELECT COUNT(*) as count FROM audit_log')
        stats['audit_log_count'] = cur.fetchone()['count']
        
        cur.close()
        conn.close()
        
        return jsonify(stats)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=True)

