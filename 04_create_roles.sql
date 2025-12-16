-- ============================================
-- Создание ролей и пользователей
-- ============================================

-- Роль администратора БД (полный доступ)
CREATE ROLE db_admin WITH
    LOGIN
    PASSWORD 'admin_pass_2024'
    CREATEDB
    CREATEROLE;

-- Роль менеджера продаж (доступ к заказам, клиентам, книгам)
CREATE ROLE sales_manager WITH
    LOGIN
    PASSWORD 'sales_pass_2024';

-- Роль менеджера склада (доступ к складу, поставкам, книгам)
CREATE ROLE warehouse_manager WITH
    LOGIN
    PASSWORD 'warehouse_pass_2024';

-- Роль кассира (доступ только на чтение заказов и книг, вставка новых заказов)
CREATE ROLE cashier WITH
    LOGIN
    PASSWORD 'cashier_pass_2024';

-- Роль аналитика (только чтение всех данных)
CREATE ROLE analyst WITH
    LOGIN
    PASSWORD 'analyst_pass_2024';

-- Роль аудитора (доступ к журналу аудита)
CREATE ROLE auditor WITH
    LOGIN
    PASSWORD 'auditor_pass_2024';

-- ============================================
-- Назначение привилегий администратору
-- ============================================

GRANT ALL PRIVILEGES ON DATABASE bookstore TO db_admin;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO db_admin;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO db_admin;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO db_admin;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO db_admin;

-- ============================================
-- Назначение привилегий менеджеру продаж
-- ============================================

-- Полный доступ к клиентам, заказам, составу заказов
GRANT SELECT, INSERT, UPDATE, DELETE ON customers TO sales_manager;
GRANT SELECT, INSERT, UPDATE, DELETE ON orders TO sales_manager;
GRANT SELECT, INSERT, UPDATE, DELETE ON order_items TO sales_manager;

-- Чтение книг, авторов, жанров, издательств
GRANT SELECT ON books TO sales_manager;
GRANT SELECT ON authors TO sales_manager;
GRANT SELECT ON genres TO sales_manager;
GRANT SELECT ON publishers TO sales_manager;

-- Чтение склада (для проверки наличия)
GRANT SELECT ON warehouse TO sales_manager;

-- Доступ к последовательностям
GRANT USAGE, SELECT ON SEQUENCE customers_customer_id_seq TO sales_manager;
GRANT USAGE, SELECT ON SEQUENCE orders_order_id_seq TO sales_manager;
GRANT USAGE, SELECT ON SEQUENCE order_items_order_item_id_seq TO sales_manager;

-- ============================================
-- Назначение привилегий менеджеру склада
-- ============================================

-- Полный доступ к складу, поставкам, составу поставок
GRANT SELECT, INSERT, UPDATE, DELETE ON warehouse TO warehouse_manager;
GRANT SELECT, INSERT, UPDATE, DELETE ON supplies TO warehouse_manager;
GRANT SELECT, INSERT, UPDATE, DELETE ON supply_items TO warehouse_manager;

-- Полный доступ к поставщикам
GRANT SELECT, INSERT, UPDATE, DELETE ON suppliers TO warehouse_manager;

-- Чтение книг, авторов, жанров, издательств
GRANT SELECT ON books TO warehouse_manager;
GRANT SELECT ON authors TO warehouse_manager;
GRANT SELECT ON genres TO warehouse_manager;
GRANT SELECT ON publishers TO warehouse_manager;

-- Доступ к последовательностям
GRANT USAGE, SELECT ON SEQUENCE warehouse_warehouse_id_seq TO warehouse_manager;
GRANT USAGE, SELECT ON SEQUENCE supplies_supply_id_seq TO warehouse_manager;
GRANT USAGE, SELECT ON SEQUENCE supply_items_supply_item_id_seq TO warehouse_manager;
GRANT USAGE, SELECT ON SEQUENCE suppliers_supplier_id_seq TO warehouse_manager;

-- ============================================
-- Назначение привилегий кассиру
-- ============================================

-- Чтение клиентов, книг, склада
GRANT SELECT ON customers TO cashier;
GRANT SELECT ON books TO cashier;
GRANT SELECT ON authors TO cashier;
GRANT SELECT ON genres TO cashier;
GRANT SELECT ON publishers TO cashier;
GRANT SELECT ON warehouse TO cashier;

-- Вставка и чтение заказов и состава заказов
GRANT SELECT, INSERT ON orders TO cashier;
GRANT SELECT, INSERT ON order_items TO cashier;

-- Обновление статуса заказа
GRANT UPDATE (status) ON orders TO cashier;

-- Доступ к последовательностям
GRANT USAGE, SELECT ON SEQUENCE orders_order_id_seq TO cashier;
GRANT USAGE, SELECT ON SEQUENCE order_items_order_item_id_seq TO cashier;

-- ============================================
-- Назначение привилегий аналитику
-- ============================================

-- Только чтение всех таблиц
GRANT SELECT ON ALL TABLES IN SCHEMA public TO analyst;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO analyst;

-- ============================================
-- Назначение привилегий аудитору
-- ============================================

-- Полный доступ к журналу аудита
GRANT SELECT, INSERT, UPDATE, DELETE ON audit_log TO auditor;

-- Только чтение всех остальных таблиц
GRANT SELECT ON ALL TABLES IN SCHEMA public TO auditor;

-- Доступ к последовательности
GRANT USAGE, SELECT ON SEQUENCE audit_log_audit_id_seq TO auditor;

-- ============================================
-- Создание пользователей на основе ролей
-- ============================================

-- Создание конкретных пользователей (опционально)
-- CREATE USER admin_user WITH PASSWORD 'admin_user_pass' IN ROLE db_admin;
-- CREATE USER sales_user1 WITH PASSWORD 'sales_user1_pass' IN ROLE sales_manager;
-- CREATE USER warehouse_user1 WITH PASSWORD 'warehouse_user1_pass' IN ROLE warehouse_manager;
-- CREATE USER cashier_user1 WITH PASSWORD 'cashier_user1_pass' IN ROLE cashier;
-- CREATE USER analyst_user1 WITH PASSWORD 'analyst_user1_pass' IN ROLE analyst;
-- CREATE USER auditor_user1 WITH PASSWORD 'auditor_user1_pass' IN ROLE auditor;

-- ============================================
-- Просмотр созданных ролей
-- ============================================

-- Для проверки можно выполнить:
-- \du

