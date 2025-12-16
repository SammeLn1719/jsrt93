-- ============================================
-- Создание функций и триггеров для аудита
-- ============================================

-- Функция для логирования операций INSERT
CREATE OR REPLACE FUNCTION audit_insert()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO audit_log (
        table_name,
        operation,
        record_id,
        user_name,
        operation_date,
        new_values
    ) VALUES (
        TG_TABLE_NAME,
        'INSERT',
        NEW.id,
        CURRENT_USER,
        CURRENT_TIMESTAMP,
        to_jsonb(NEW)
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Функция для логирования операций UPDATE
CREATE OR REPLACE FUNCTION audit_update()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO audit_log (
        table_name,
        operation,
        record_id,
        user_name,
        operation_date,
        old_values,
        new_values
    ) VALUES (
        TG_TABLE_NAME,
        'UPDATE',
        NEW.id,
        CURRENT_USER,
        CURRENT_TIMESTAMP,
        to_jsonb(OLD),
        to_jsonb(NEW)
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Функция для логирования операций DELETE
CREATE OR REPLACE FUNCTION audit_delete()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO audit_log (
        table_name,
        operation,
        record_id,
        user_name,
        operation_date,
        old_values
    ) VALUES (
        TG_TABLE_NAME,
        'DELETE',
        OLD.id,
        CURRENT_USER,
        CURRENT_TIMESTAMP,
        to_jsonb(OLD)
    );
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- Создание триггеров для таблицы customers
-- ============================================

CREATE TRIGGER audit_customers_insert
    AFTER INSERT ON customers
    FOR EACH ROW
    EXECUTE FUNCTION audit_insert();

CREATE TRIGGER audit_customers_update
    AFTER UPDATE ON customers
    FOR EACH ROW
    EXECUTE FUNCTION audit_update();

CREATE TRIGGER audit_customers_delete
    AFTER DELETE ON customers
    FOR EACH ROW
    EXECUTE FUNCTION audit_delete();

-- ============================================
-- Создание триггеров для таблицы books
-- ============================================

CREATE TRIGGER audit_books_insert
    AFTER INSERT ON books
    FOR EACH ROW
    EXECUTE FUNCTION audit_insert();

CREATE TRIGGER audit_books_update
    AFTER UPDATE ON books
    FOR EACH ROW
    EXECUTE FUNCTION audit_update();

CREATE TRIGGER audit_books_delete
    AFTER DELETE ON books
    FOR EACH ROW
    EXECUTE FUNCTION audit_delete();

-- ============================================
-- Создание триггеров для таблицы orders
-- ============================================

CREATE TRIGGER audit_orders_insert
    AFTER INSERT ON orders
    FOR EACH ROW
    EXECUTE FUNCTION audit_insert();

CREATE TRIGGER audit_orders_update
    AFTER UPDATE ON orders
    FOR EACH ROW
    EXECUTE FUNCTION audit_update();

CREATE TRIGGER audit_orders_delete
    AFTER DELETE ON orders
    FOR EACH ROW
    EXECUTE FUNCTION audit_delete();

-- ============================================
-- Создание триггеров для таблицы order_items
-- ============================================

CREATE TRIGGER audit_order_items_insert
    AFTER INSERT ON order_items
    FOR EACH ROW
    EXECUTE FUNCTION audit_insert();

CREATE TRIGGER audit_order_items_update
    AFTER UPDATE ON order_items
    FOR EACH ROW
    EXECUTE FUNCTION audit_update();

CREATE TRIGGER audit_order_items_delete
    AFTER DELETE ON order_items
    FOR EACH ROW
    EXECUTE FUNCTION audit_delete();

-- ============================================
-- Создание триггеров для таблицы warehouse
-- ============================================

CREATE TRIGGER audit_warehouse_insert
    AFTER INSERT ON warehouse
    FOR EACH ROW
    EXECUTE FUNCTION audit_insert();

CREATE TRIGGER audit_warehouse_update
    AFTER UPDATE ON warehouse
    FOR EACH ROW
    EXECUTE FUNCTION audit_update();

CREATE TRIGGER audit_warehouse_delete
    AFTER DELETE ON warehouse
    FOR EACH ROW
    EXECUTE FUNCTION audit_delete();

-- ============================================
-- Создание триггеров для таблицы supplies
-- ============================================

CREATE TRIGGER audit_supplies_insert
    AFTER INSERT ON supplies
    FOR EACH ROW
    EXECUTE FUNCTION audit_insert();

CREATE TRIGGER audit_supplies_update
    AFTER UPDATE ON supplies
    FOR EACH ROW
    EXECUTE FUNCTION audit_update();

CREATE TRIGGER audit_supplies_delete
    AFTER DELETE ON supplies
    FOR EACH ROW
    EXECUTE FUNCTION audit_delete();

-- ============================================
-- Создание триггеров для таблицы supply_items
-- ============================================

CREATE TRIGGER audit_supply_items_insert
    AFTER INSERT ON supply_items
    FOR EACH ROW
    EXECUTE FUNCTION audit_insert();

CREATE TRIGGER audit_supply_items_update
    AFTER UPDATE ON supply_items
    FOR EACH ROW
    EXECUTE FUNCTION audit_update();

CREATE TRIGGER audit_supply_items_delete
    AFTER DELETE ON supply_items
    FOR EACH ROW
    EXECUTE FUNCTION audit_delete();

-- ============================================
-- Создание триггеров для таблицы authors
-- ============================================

CREATE TRIGGER audit_authors_insert
    AFTER INSERT ON authors
    FOR EACH ROW
    EXECUTE FUNCTION audit_insert();

CREATE TRIGGER audit_authors_update
    AFTER UPDATE ON authors
    FOR EACH ROW
    EXECUTE FUNCTION audit_update();

CREATE TRIGGER audit_authors_delete
    AFTER DELETE ON authors
    FOR EACH ROW
    EXECUTE FUNCTION audit_delete();

-- ============================================
-- Создание триггеров для таблицы suppliers
-- ============================================

CREATE TRIGGER audit_suppliers_insert
    AFTER INSERT ON suppliers
    FOR EACH ROW
    EXECUTE FUNCTION audit_insert();

CREATE TRIGGER audit_suppliers_update
    AFTER UPDATE ON suppliers
    FOR EACH ROW
    EXECUTE FUNCTION audit_update();

CREATE TRIGGER audit_suppliers_delete
    AFTER DELETE ON suppliers
    FOR EACH ROW
    EXECUTE FUNCTION audit_delete();

-- ============================================
-- Примечание: Для таблиц с разными именами полей ID
-- нужно создать отдельные функции или использовать
-- динамическое определение ID
-- ============================================

-- Улучшенная функция для аудита (универсальная)
CREATE OR REPLACE FUNCTION audit_trigger_function()
RETURNS TRIGGER AS $$
DECLARE
    record_id_value INTEGER;
    old_data JSONB;
    new_data JSONB;
BEGIN
    -- Определение ID записи
    IF TG_OP = 'DELETE' THEN
        record_id_value := (row_to_json(OLD)->>'id')::INTEGER;
        old_data := to_jsonb(OLD);
        new_data := NULL;
    ELSIF TG_OP = 'UPDATE' THEN
        record_id_value := (row_to_json(NEW)->>'id')::INTEGER;
        old_data := to_jsonb(OLD);
        new_data := to_jsonb(NEW);
    ELSIF TG_OP = 'INSERT' THEN
        record_id_value := (row_to_json(NEW)->>'id')::INTEGER;
        old_data := NULL;
        new_data := to_jsonb(NEW);
    END IF;

    INSERT INTO audit_log (
        table_name,
        operation,
        record_id,
        user_name,
        operation_date,
        old_values,
        new_values
    ) VALUES (
        TG_TABLE_NAME,
        TG_OP,
        record_id_value,
        CURRENT_USER,
        CURRENT_TIMESTAMP,
        old_data,
        new_data
    );

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    ELSE
        RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Однако, так как у нас разные имена полей ID в разных таблицах,
-- оставим отдельные функции для каждой таблицы с правильным именем поля

-- Пересоздание функций с учетом разных имен полей ID
DROP FUNCTION IF EXISTS audit_insert() CASCADE;
DROP FUNCTION IF EXISTS audit_update() CASCADE;
DROP FUNCTION IF EXISTS audit_delete() CASCADE;

-- Универсальная функция аудита с динамическим определением ID
CREATE OR REPLACE FUNCTION audit_trigger()
RETURNS TRIGGER AS $$
DECLARE
    record_id_value INTEGER;
    old_data JSONB;
    new_data JSONB;
    id_column_name TEXT;
BEGIN
    -- Определение имени колонки ID в зависимости от таблицы
    CASE TG_TABLE_NAME
        WHEN 'customers' THEN id_column_name := 'customer_id';
        WHEN 'books' THEN id_column_name := 'book_id';
        WHEN 'orders' THEN id_column_name := 'order_id';
        WHEN 'order_items' THEN id_column_name := 'order_item_id';
        WHEN 'warehouse' THEN id_column_name := 'warehouse_id';
        WHEN 'supplies' THEN id_column_name := 'supply_id';
        WHEN 'supply_items' THEN id_column_name := 'supply_item_id';
        WHEN 'authors' THEN id_column_name := 'author_id';
        WHEN 'genres' THEN id_column_name := 'genre_id';
        WHEN 'publishers' THEN id_column_name := 'publisher_id';
        WHEN 'suppliers' THEN id_column_name := 'supplier_id';
        ELSE id_column_name := 'id';
    END CASE;

    -- Получение значения ID
    IF TG_OP = 'DELETE' THEN
        record_id_value := (row_to_json(OLD)->>id_column_name)::INTEGER;
        old_data := to_jsonb(OLD);
        new_data := NULL;
    ELSIF TG_OP = 'UPDATE' THEN
        record_id_value := (row_to_json(NEW)->>id_column_name)::INTEGER;
        old_data := to_jsonb(OLD);
        new_data := to_jsonb(NEW);
    ELSIF TG_OP = 'INSERT' THEN
        record_id_value := (row_to_json(NEW)->>id_column_name)::INTEGER;
        old_data := NULL;
        new_data := to_jsonb(NEW);
    END IF;

    INSERT INTO audit_log (
        table_name,
        operation,
        record_id,
        user_name,
        operation_date,
        old_values,
        new_values
    ) VALUES (
        TG_TABLE_NAME,
        TG_OP,
        record_id_value,
        CURRENT_USER,
        CURRENT_TIMESTAMP,
        old_data,
        new_data
    );

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    ELSE
        RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Удаление старых триггеров
DROP TRIGGER IF EXISTS audit_customers_insert ON customers;
DROP TRIGGER IF EXISTS audit_customers_update ON customers;
DROP TRIGGER IF EXISTS audit_customers_delete ON customers;
DROP TRIGGER IF EXISTS audit_books_insert ON books;
DROP TRIGGER IF EXISTS audit_books_update ON books;
DROP TRIGGER IF EXISTS audit_books_delete ON books;
DROP TRIGGER IF EXISTS audit_orders_insert ON orders;
DROP TRIGGER IF EXISTS audit_orders_update ON orders;
DROP TRIGGER IF EXISTS audit_orders_delete ON orders;
DROP TRIGGER IF EXISTS audit_order_items_insert ON order_items;
DROP TRIGGER IF EXISTS audit_order_items_update ON order_items;
DROP TRIGGER IF EXISTS audit_order_items_delete ON order_items;
DROP TRIGGER IF EXISTS audit_warehouse_insert ON warehouse;
DROP TRIGGER IF EXISTS audit_warehouse_update ON warehouse;
DROP TRIGGER IF EXISTS audit_warehouse_delete ON warehouse;
DROP TRIGGER IF EXISTS audit_supplies_insert ON supplies;
DROP TRIGGER IF EXISTS audit_supplies_update ON supplies;
DROP TRIGGER IF EXISTS audit_supplies_delete ON supplies;
DROP TRIGGER IF EXISTS audit_supply_items_insert ON supply_items;
DROP TRIGGER IF EXISTS audit_supply_items_update ON supply_items;
DROP TRIGGER IF EXISTS audit_supply_items_delete ON supply_items;
DROP TRIGGER IF EXISTS audit_authors_insert ON authors;
DROP TRIGGER IF EXISTS audit_authors_update ON authors;
DROP TRIGGER IF EXISTS audit_authors_delete ON authors;
DROP TRIGGER IF EXISTS audit_suppliers_insert ON suppliers;
DROP TRIGGER IF EXISTS audit_suppliers_update ON suppliers;
DROP TRIGGER IF EXISTS audit_suppliers_delete ON suppliers;

-- Создание новых триггеров с универсальной функцией
CREATE TRIGGER audit_customers_trigger
    AFTER INSERT OR UPDATE OR DELETE ON customers
    FOR EACH ROW
    EXECUTE FUNCTION audit_trigger();

CREATE TRIGGER audit_books_trigger
    AFTER INSERT OR UPDATE OR DELETE ON books
    FOR EACH ROW
    EXECUTE FUNCTION audit_trigger();

CREATE TRIGGER audit_orders_trigger
    AFTER INSERT OR UPDATE OR DELETE ON orders
    FOR EACH ROW
    EXECUTE FUNCTION audit_trigger();

CREATE TRIGGER audit_order_items_trigger
    AFTER INSERT OR UPDATE OR DELETE ON order_items
    FOR EACH ROW
    EXECUTE FUNCTION audit_trigger();

CREATE TRIGGER audit_warehouse_trigger
    AFTER INSERT OR UPDATE OR DELETE ON warehouse
    FOR EACH ROW
    EXECUTE FUNCTION audit_trigger();

CREATE TRIGGER audit_supplies_trigger
    AFTER INSERT OR UPDATE OR DELETE ON supplies
    FOR EACH ROW
    EXECUTE FUNCTION audit_trigger();

CREATE TRIGGER audit_supply_items_trigger
    AFTER INSERT OR UPDATE OR DELETE ON supply_items
    FOR EACH ROW
    EXECUTE FUNCTION audit_trigger();

CREATE TRIGGER audit_authors_trigger
    AFTER INSERT OR UPDATE OR DELETE ON authors
    FOR EACH ROW
    EXECUTE FUNCTION audit_trigger();

CREATE TRIGGER audit_suppliers_trigger
    AFTER INSERT OR UPDATE OR DELETE ON suppliers
    FOR EACH ROW
    EXECUTE FUNCTION audit_trigger();

