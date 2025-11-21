-- ===========================================
-- Модуль 17. Часть 5.3
-- Задание 2. БД «Музыкальная коллекция»
-- Хранимые процедуры
-- -------------------------------------------
-- Предполагаемая структура таблиц:
--   styles (
--       id   INT PK,
--       name VARCHAR(100)
--   )
--
--   publishers (
--       id      INT PK,
--       name    VARCHAR(150),
--       address VARCHAR(200),
--       phone   VARCHAR(50),
--       site    VARCHAR(200)
--   )
--
--   discs (
--       id            INT PK,
--       title         VARCHAR(200),
--       style_id      INT,
--       publisher_id  INT,
--       release_date  DATE
--   )
--
--   songs (
--       id       INT PK,
--       title    VARCHAR(200),
--       duration INT,
--       disc_id  INT
--   )
--
-- При необходимости адаптируйте имена полей/таблиц под вашу схему.
-- ===========================================

DELIMITER //


-- 1) Хранимая процедура показывает полную информацию
--    о музыкальных дисках
--    (диск, стиль, издатель, дата выхода, количество песен)

DROP PROCEDURE IF EXISTS sp_show_all_discs //
CREATE PROCEDURE sp_show_all_discs()
BEGIN
    SELECT
        d.id,
        d.title                             AS disc_title,
        s.name                              AS style_name,
        p.name                              AS publisher_name,
        d.release_date,
        COUNT(sg.id)                        AS songs_count
    FROM discs      AS d
    JOIN styles     AS s  ON d.style_id     = s.id
    JOIN publishers AS p  ON d.publisher_id = p.id
    LEFT JOIN songs AS sg ON sg.disc_id     = d.id
    GROUP BY
        d.id,
        d.title,
        s.name,
        p.name,
        d.release_date
    ORDER BY d.release_date, d.title;
END //


-- 2) Хранимая процедура показывает полную информацию
--    о всех музыкальных дисках конкретного издателя.
--    Название издателя передаётся параметром.

DROP PROCEDURE IF EXISTS sp_show_discs_by_publisher //
CREATE PROCEDURE sp_show_discs_by_publisher(
    IN p_publisher_name VARCHAR(150)
)
BEGIN
    SELECT
        d.id,
        d.title                             AS disc_title,
        s.name                              AS style_name,
        p.name                              AS publisher_name,
        d.release_date,
        COUNT(sg.id)                        AS songs_count
    FROM discs      AS d
    JOIN styles     AS s  ON d.style_id     = s.id
    JOIN publishers AS p  ON d.publisher_id = p.id
    LEFT JOIN songs AS sg ON sg.disc_id     = d.id
    WHERE p.name = p_publisher_name
    GROUP BY
        d.id,
        d.title,
        s.name,
        p.name,
        d.release_date
    ORDER BY d.release_date, d.title;
END //


-- 3) Хранимая процедура показывает название самого
--    популярного стиля.
--    Популярность определяется по количеству дисков в коллекции.

DROP PROCEDURE IF EXISTS sp_most_popular_style //
CREATE PROCEDURE sp_most_popular_style()
BEGIN
    SELECT
        s.id,
        s.name             AS style_name,
        COUNT(d.id)        AS discs_count
    FROM styles AS s
    LEFT JOIN discs AS d ON d.style_id = s.id
    GROUP BY
        s.id,
        s.name
    ORDER BY discs_count DESC
    LIMIT 1;
END //


-- 4) Хранимая процедура отображает информацию о диске
--    конкретного стиля с наибольшим количеством песен.
--    Название стиля передаётся параметром.
--    Если передано слово 'all', анализ ведётся по всем стилям.

DROP PROCEDURE IF EXISTS sp_disc_with_max_songs //
CREATE PROCEDURE sp_disc_with_max_songs(
    IN p_style_name VARCHAR(100)
)
BEGIN
    /*
      Логика:
      - Если p_style_name = 'all' → смотрим все диски.
      - Иначе фильтруем по стилю с указанным названием.
      - Выбираем диск(и) с максимальным количеством песен.
    */

    IF p_style_name = 'all' THEN
        -- По всем стилям
        SELECT
            d.id,
            d.title                     AS disc_title,
            s.name                      AS style_name,
            p.name                      AS publisher_name,
            d.release_date,
            COUNT(sg.id)                AS songs_count
        FROM discs      AS d
        JOIN styles     AS s  ON d.style_id     = s.id
        JOIN publishers AS p  ON d.publisher_id = p.id
        LEFT JOIN songs AS sg ON sg.disc_id     = d.id
        GROUP BY
            d.id,
            d.title,
            s.name,
            p.name,
            d.release_date
        HAVING COUNT(sg.id) = (
            SELECT MAX(cnt)
            FROM (
                SELECT
                    d2.id,
                    COUNT(sg2.id) AS cnt
                FROM discs      AS d2
                LEFT JOIN songs AS sg2 ON sg2.disc_id = d2.id
                GROUP BY d2.id
            ) AS t
        );
    ELSE
        -- Только по заданному стилю
        SELECT
            d.id,
            d.title                     AS disc_title,
            s.name                      AS style_name,
            p.name                      AS publisher_name,
            d.release_date,
            COUNT(sg.id)                AS songs_count
        FROM discs      AS d
        JOIN styles     AS s  ON d.style_id     = s.id
        JOIN publishers AS p  ON d.publisher_id = p.id
        LEFT JOIN songs AS sg ON sg.disc_id     = d.id
        WHERE s.name = p_style_name
        GROUP BY
            d.id,
            d.title,
            s.name,
            p.name,
            d.release_date
        HAVING COUNT(sg.id) = (
            SELECT MAX(cnt)
            FROM (
                SELECT
                    d2.id,
                    COUNT(sg2.id) AS cnt
                FROM discs      AS d2
                JOIN styles     AS s2  ON d2.style_id = s2.id
                LEFT JOIN songs AS sg2 ON sg2.disc_id = d2.id
                WHERE s2.name = p_style_name
                GROUP BY d2.id
            ) AS t
        );
    END IF;
END //


-- 5) Хранимая процедура удаляет все диски заданного стиля.
--    Название стиля передаётся параметром.
--    Процедура возвращает количество удалённых альбомов.

DROP PROCEDURE IF EXISTS sp_delete_discs_by_style //
CREATE PROCEDURE sp_delete_discs_by_style(
    IN p_style_name VARCHAR(100)
)
BEGIN
    /*
      В реальной БД нужно сначала удалить связанные песни, иначе
      могут сработать ограничения внешних ключей (FOREIGN KEY).
      Здесь демонстрационный вариант: сначала удаляем песни,
      потом диски.
    */

    DECLARE v_style_id INT;

    -- Определяем id стиля
    SELECT id INTO v_style_id
    FROM styles
    WHERE name = p_style_name
    LIMIT 1;

    IF v_style_id IS NULL THEN
        -- Стиль не найден
        SELECT 0 AS deleted_albums;
    ELSE
        -- Сначала удаляем песни с дисков этого стиля
        DELETE sg
        FROM songs AS sg
        JOIN discs AS d ON sg.disc_id = d.id
        WHERE d.style_id = v_style_id;

        -- Теперь удаляем диски
        DELETE FROM discs
        WHERE style_id = v_style_id;

        SELECT ROW_COUNT() AS deleted_albums;
    END IF;
END //


-- 6) Хранимая процедура отображает информацию
--    о самом "старом" альбоме и самом "молодом".
--    Старость и молодость определяются по дате выпуска (release_date).

DROP PROCEDURE IF EXISTS sp_oldest_and_newest_albums //
CREATE PROCEDURE sp_oldest_and_newest_albums()
BEGIN
    /*
      Вернём две строки:
      - первая: самый старый альбом (минимальная дата)
      - вторая: самый молодой альбом (максимальная дата)
    */

    -- Самый старый альбом
    SELECT
        'oldest'        AS album_type,
        d.id,
        d.title         AS disc_title,
        s.name          AS style_name,
        p.name          AS publisher_name,
        d.release_date
    FROM discs      AS d
    JOIN styles     AS s  ON d.style_id     = s.id
    JOIN publishers AS p  ON d.publisher_id = p.id
    WHERE d.release_date = (
        SELECT MIN(release_date) FROM discs
    )
    ORDER BY d.id
    LIMIT 1;

    -- Самый молодой альбом
    SELECT
        'newest'        AS album_type,
        d.id,
        d.title         AS disc_title,
        s.name          AS style_name,
        p.name          AS publisher_name,
        d.release_date
    FROM discs      AS d
    JOIN styles     AS s  ON d.style_id     = s.id
    JOIN publishers AS p  ON d.publisher_id = p.id
    WHERE d.release_date = (
        SELECT MAX(release_date) FROM discs
    )
    ORDER BY d.id
    LIMIT 1;
END //


-- 7) Хранимая процедура удаляет все диски,
--    в названии которых есть заданное слово.
--    Слово передаётся в качестве параметра.
--    Процедура возвращает количество удалённых альбомов.

DROP PROCEDURE IF EXISTS sp_delete_discs_by_word //
CREATE PROCEDURE sp_delete_discs_by_word(
    IN p_word VARCHAR(100)
)
BEGIN
    /*
      Аналогично, при наличии внешних ключей:
      сначала удаляем песни с этих дисков, потом сами диски.
    */

    -- Удаляем песни
    DELETE sg
    FROM songs AS sg
    JOIN discs AS d ON sg.disc_id = d.id
    WHERE d.title LIKE CONCAT('%', p_word, '%');

    -- Удаляем диски и возвращаем количество удалённых
    DELETE FROM discs
    WHERE title LIKE CONCAT('%', p_word, '%');

    SELECT ROW_COUNT() AS deleted_albums;
END //


DELIMITER ;
