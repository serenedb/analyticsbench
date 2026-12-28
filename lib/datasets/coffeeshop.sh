SIZES='[1-9][0-9]*m'

COFFEESHOP=https://raw.githubusercontent.com/JosueBogran/coffeeshopdatageneratorv2/2a99993b6bca94c0bc04fae7c695e86cd152add1

prepare() {
    local orders="${SIZE%m}000000" q from to
    fetch "$COFFEESHOP/Dim_Products.csv" "$DOWNLOADS/products.csv"
    fetch "$COFFEESHOP/Dim_Locations.csv" "$DOWNLOADS/locations.csv"
    mkdir -p "$WORK/part0"
    shell "
        COPY (SELECT record_id, product_id, name, category, subcategory, standard_cost::DOUBLE AS standard_cost,
                     standard_price::DOUBLE AS standard_price, from_date, to_date
              FROM read_csv('$DOWNLOADS/products.csv', header = true))
            TO 'part0/dim_products.parquet' (FORMAT parquet);
        COPY (SELECT record_id, location_id, city, state, country, region
              FROM read_csv('$DOWNLOADS/locations.csv', header = true, all_varchar = true))
            TO 'part0/dim_locations.parquet' (FORMAT parquet);
        CREATE MACRO draw(key, salt) AS (hash(key || '/' || salt) % 1000000)::DOUBLE / 1000000;
        CREATE TABLE month_weights AS SELECT * FROM (VALUES
            (2023, 1, 1.00), (2023, 2, 0.90), (2023, 3, 0.95), (2023, 4, 1.05), (2023, 5, 1.12), (2023, 6, 1.05),
            (2023, 7, 1.00), (2023, 8, 1.15), (2023, 9, 1.17), (2023, 10, 1.09), (2023, 11, 1.25), (2023, 12, 1.22),
            (2024, 1, 1.04), (2024, 2, 1.32), (2024, 3, 1.28), (2024, 4, 1.13), (2024, 5, 1.35), (2024, 6, 1.40),
            (2024, 7, 1.42), (2024, 8, 1.48), (2024, 9, 1.50), (2024, 10, 1.37), (2024, 11, 1.45), (2024, 12, 1.60)
            ) AS w(year, month, weight);
        CREATE TABLE region_weights AS SELECT * FROM (VALUES
            (1, 0.90, 1.00, 1.30), (2, 0.90, 1.00, 1.25), (3, 0.95, 1.00, 1.15), (4, 1.00, 1.00, 1.05),
            (5, 1.05, 1.00, 1.00), (6, 1.10, 0.90, 0.95), (7, 1.15, 0.85, 0.90), (8, 1.15, 0.85, 0.90),
            (9, 1.05, 1.00, 1.00), (10, 1.00, 1.00, 1.10), (11, 0.95, 1.00, 1.15), (12, 0.90, 1.00, 1.25)
            ) AS w(month, southeast, south, west);
        CREATE TABLE locations AS SELECT location_id,
            CASE WHEN draw(location_id, 'trend') < 0.3 THEN 0.0008 WHEN draw(location_id, 'trend') < 0.8 THEN 0
                 ELSE -0.0008 END AS trend,
            draw(location_id, 'base') * 0.6 + 0.7 AS base_traffic,
            CASE WHEN draw(location_id, 'region') < 0.25 THEN 'Southeast' WHEN draw(location_id, 'region') < 0.5 THEN 'South'
                 WHEN draw(location_id, 'region') < 0.75 THEN 'West' ELSE 'North' END AS region
            FROM read_parquet('part0/dim_locations.parquet');
        CREATE TABLE calendar AS SELECT d::DATE AS order_date, extract(YEAR FROM d) AS year, extract(MONTH FROM d) AS month,
            extract(DOY FROM d) AS day_of_year,
            round(1 + 0.2 * sin(extract(DOY FROM d) * 2 * pi() / 365), 4) AS seasonality,
            round([1.0, 1.0, 1.0, 1.05, 1.15, 1.25, 1.2][extract(DOW FROM d) + 1] / 7.65 * 7, 4) AS weekday
            FROM range(TIMESTAMP '2023-01-01', TIMESTAMP '2025-01-01', INTERVAL 1 DAY) AS t(d);
        CREATE TABLE traffic AS SELECT c.order_date, c.year, c.month, l.location_id, l.region,
            round(l.base_traffic * (1 + l.trend * c.day_of_year) * c.seasonality
                  * (draw(l.location_id || c.order_date::VARCHAR, 'noise') * 0.04 + 0.98) * c.weekday
                  * CASE l.region WHEN 'Southeast' THEN w.southeast WHEN 'South' THEN w.south WHEN 'West' THEN w.west
                                  ELSE 1 END, 4) AS multiplier
            FROM calendar c CROSS JOIN locations l JOIN region_weights w ON w.month = c.month;
        CREATE TABLE days AS SELECT t.order_date, t.month, t.location_id, t.region,
            round($orders * w.weight / (SELECT sum(weight) FROM month_weights)
                  / sum(t.multiplier) OVER (PARTITION BY t.year, t.month) * t.multiplier)::BIGINT AS orders
            FROM traffic t JOIN month_weights w ON w.year = t.year AND w.month = t.month;
        COPY (SELECT * FROM days WHERE orders > 0) TO '$DOWNLOADS/days.parquet' (FORMAT parquet);"
    for (( q = 0; q < 8; q++ )); do
        from=$(date -u -d "2023-01-01 + $(( q * 3 )) months" +%F)
        to=$(date -u -d "2023-01-01 + $(( q * 3 + 3 )) months" +%F)
        mkdir -p "$WORK/part$q"
        step "quarter from $from"
        shell "
            CREATE MACRO draw(key, salt) AS (hash(key || '/' || salt) % 1000000)::DOUBLE / 1000000;
            COPY (
                WITH orders AS (
                    SELECT sha256(d.order_date::VARCHAR || '_' || d.location_id || '_' || i::VARCHAR) AS order_id,
                           d.order_date, d.location_id, d.region, d.month
                    FROM read_parquet('$DOWNLOADS/days.parquet') d, unnest(range(1, d.orders + 1)) AS u(i)
                    WHERE d.order_date >= DATE '$from' AND d.order_date < DATE '$to'),
                lines AS (
                    SELECT o.*, line,
                           CASE WHEN draw(order_id, 'time') < 0.5 THEN 'Morning'
                                WHEN draw(order_id, 'time2') < 0.8 THEN 'Afternoon' ELSE 'Night' END AS time_of_day
                    FROM orders o, unnest(range(1, 1 + CASE WHEN draw(order_id, 'l1') < 0.6 THEN 1
                        WHEN draw(order_id, 'l2') < 0.9 THEN 2 WHEN draw(order_id, 'l3') < 0.95 THEN 3
                        WHEN draw(order_id, 'l4') < 0.96 THEN 4 ELSE 5 END)) AS u(line)),
                keyed AS (
                    SELECT *, order_id || '_' || line::VARCHAR AS k,
                           CASE WHEN month IN (12, 1, 2) THEN 'winter' WHEN month IN (3, 4, 5) THEN 'spring'
                                WHEN month IN (6, 7, 8) THEN 'summer' ELSE 'fall' END AS season FROM lines),
                items AS (
                    SELECT *, draw(k, 'product') AS pick,
                           [5, 6][1 + floor(draw(k, 'cold') * 2)::INTEGER] AS cold,
                           [1, 2, 3, 4, 7, 8, 9, 10][1 + floor(draw(k, 'warm') * 8)::INTEGER] AS warm,
                           [11, 12, 13][1 + floor(draw(k, 'other') * 3)::INTEGER] AS other,
                           CASE WHEN draw(k, 'q1') < 0.4 THEN 1 WHEN draw(k, 'q2') < 0.7 THEN 2
                                WHEN draw(k, 'q3') < 0.85 THEN 3 WHEN draw(k, 'q4') < 0.95 THEN 4 ELSE 5 END AS quantity,
                           CASE WHEN draw(k, 'd1') < 0.8 THEN 0 ELSE floor(draw(k, 'd2') * 15)::INTEGER + 1 END AS discount
                    FROM keyed),
                sold AS (
                    SELECT *, CASE WHEN season = 'summer' THEN CASE WHEN pick < 0.4 THEN cold WHEN pick < 0.9 THEN warm
                                                                    ELSE other END
                                   ELSE CASE WHEN pick < 0.7 THEN warm WHEN pick < 0.8 THEN cold ELSE other END
                              END AS product_id FROM items)
                SELECT s.order_id, s.order_date, s.time_of_day, s.season, s.month, s.location_id, s.region,
                       p.name AS product_name, s.quantity,
                       round(p.standard_price * ((100 - s.discount) / 100.0) * s.quantity, 2)::DOUBLE AS sales_amount,
                       s.discount AS discount_percentage, s.product_id
                FROM sold s JOIN read_parquet('part0/dim_products.parquet') p
                  ON p.product_id = s.product_id AND s.order_date BETWEEN p.from_date AND p.to_date)
            TO 'part$q/fact_sales.parquet' (FORMAT parquet);"
    done
}
