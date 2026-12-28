-- Q01 average price per year
SELECT extract(YEAR FROM date) AS year, round(avg(price)) AS price, count(*) AS sales FROM uk_price_paid GROUP BY year ORDER BY year;
-- Q02 average price per year in London
SELECT extract(YEAR FROM date) AS year, round(avg(price)) AS price, count(*) AS sales FROM uk_price_paid WHERE town = 'LONDON' GROUP BY year ORDER BY year;
-- Q03 the most expensive neighbourhoods since 2020 with at least 100 sales
SELECT town, district, count(*) AS sales, round(avg(price)) AS price FROM uk_price_paid WHERE date >= DATE '2020-01-01' GROUP BY town, district HAVING count(*) >= 100 ORDER BY price DESC, town, district LIMIT 100;
