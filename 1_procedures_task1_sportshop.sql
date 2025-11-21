-- ===========================================
-- Модуль 17. Часть 5.3
-- Задание 1. БД «Спортивный магазин»
-- Хранимые процедуры
-- -------------------------------------------
-- Предполагаемая структура таблиц:
--   goods (
--       id INT PK,
--       name VARCHAR(100),
--       type_id INT,
--       manufacturer_id INT,
--       price DECIMAL(10,2),
--       quantity INT
--   )
--
--   goods_types (
--       id INT PK,
--       name VARCHAR(100)
--   )
--
--   manufacturers (
--       id INT PK,
--       name VARCHAR(100)
--   )
--
--   customers (
--       id INT PK,
--       full_name VARCHAR(150),
--       registration_date DATE
--   )
--
--   salesmen (
--       id INT PK,
--       full_name VARCHAR(150)
--   )
--
--   sales (
--       id INT PK,
--       salesman_id INT,
--       customer_id INT,
--       good_id INT,
--       quantity INT,
--       amount DECIMAL(10,2),
--       sale_date DATE
--   )
-- При необходимости адаптируйте имена полей/таблиц под вашу схему.
-- ===========================================

DELIMITER //


-- 1) Хранимая процедура отображает полную информацию о всех товарах
--    (товар, вид, производитель, цена, количество)

DROP PROCEDURE IF EXISTS sp_show_all_goods //
CREATE PROCEDURE sp_show_all_goods()
BEGIN
    SELECT
        g.id,
        g.name                 AS good_name,
        t.name                 AS type_name,
        m.name                 AS manufacturer_name,
        g.price,
        g.quantity
    FROM goods AS g
    JOIN goods_types   AS t ON g.type_id         = t.id
    JOIN manufacturers AS m ON g.manufacturer_id = m.id
    ORDER BY t.name, g.name;
END //
 

-- 2) Хранимая процедура показывает полную информацию
--    о товаре конкретного вида (вид передаётся параметром).
--    Если, например, p_type_name = 'Обувь', должны показать всю обувь.

DROP PROCEDURE IF EXISTS sp_show_goods_by_type //
CREATE PROCEDURE sp_show_goods_by_type(
    IN p_type_name VARCHAR(100)
)
BEGIN
    SELECT
        g.id,
        g.name                 AS good_name,
        t.name                 AS type_name,
        m.name                 AS manufacturer_name,
        g.price,
        g.quantity
    FROM goods AS g
    JOIN goods_types   AS t ON g.type_id         = t.id
    JOIN manufacturers AS m ON g.manufacturer_id = m.id
    WHERE t.name = p_type_name
    ORDER BY g.name;
END //


-- 3) Хранимая процедура показывает топ-3 самых старых клиентов
--    (по дате регистрации: самая ранняя дата = самый "старый" клиент)

DROP PROCEDURE IF EXISTS sp_top3_oldest_customers //
CREATE PROCEDURE sp_top3_oldest_customers()
BEGIN
    SELECT
        c.id,
        c.full_name,
        c.registration_date
    FROM customers AS c
    ORDER BY c.registration_date ASC
    LIMIT 3;
END //


-- 4) Хранимая процедура показывает информацию о самом успешном продавце.
--    Успешность = максимальная суммарная выручка (amount) по всем продажам.

DROP PROCEDURE IF EXISTS sp_best_salesman //
CREATE PROCEDURE sp_best_salesman()
BEGIN
    SELECT
        sm.id,
        sm.full_name,
        SUM(s.amount) AS total_sales
    FROM sales AS s
    JOIN salesmen AS sm ON s.salesman_id = sm.id
    GROUP BY sm.id, sm.full_name
    ORDER BY total_sales DESC
    LIMIT 1;
END //


-- 5) Хранимая процедура проверяет, есть ли хоть один товар указанного
--    производителя в наличии (quantity > 0).
--    Название производителя передаётся параметром.
--    Процедура возвращает 'yes', если есть, и 'no' — если нет.

DROP PROCEDURE IF EXISTS sp_check_manufacturer_in_stock //
CREATE PROCEDURE sp_check_manufacturer_in_stock(
    IN p_manufacturer_name VARCHAR(100)
)
BEGIN
    DECLARE v_cnt INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_cnt
    FROM goods AS g
    JOIN manufacturers AS m ON g.manufacturer_id = m.id
    WHERE m.name = p_manufacturer_name
      AND g.quantity > 0;

    IF v_cnt > 0 THEN
        SELECT 'yes' AS result;
    ELSE
        SELECT 'no' AS result;
    END IF;
END //


-- 6) Хранимая процедура отображает информацию
--    о самом популярном производителе среди покупателей.
--    Популярность = максимальная общая сумма продаж (amount).

DROP PROCEDURE IF EXISTS sp_most_popular_manufacturer //
CREATE PROCEDURE sp_most_popular_manufacturer()
BEGIN
    SELECT
        m.id,
        m.name,
        SUM(s.amount) AS total_sales
    FROM sales AS s
    JOIN goods         AS g ON s.good_id          = g.id
    JOIN manufacturers AS m ON g.manufacturer_id  = m.id
    GROUP BY m.id, m.name
    ORDER BY total_sales DESC
    LIMIT 1;
END //


-- 7) Хранимая процедура удаляет всех клиентов,
--    зарегистрированных после указанной даты.
--    Дата передаётся параметром.
--    Процедура возвращает количество удалённых записей.

DROP PROCEDURE IF EXISTS sp_delete_customers_after_date //
CREATE PROCEDURE sp_delete_customers_after_date(
    IN p_date DATE
)
BEGIN
    DELETE FROM customers
    WHERE registration_date > p_date;

    -- Возвращаем количество удалённых строк
    SELECT ROW_COUNT() AS deleted_count;
END //


DELIMITER ;
