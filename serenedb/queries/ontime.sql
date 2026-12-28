-- Q01 flights a month on average
SELECT avg(flights) FROM (SELECT year, month, count(*) AS flights FROM ontime GROUP BY year, month) AS months;
-- Q02 flights per day of the week, 2000 to 2008
SELECT day_of_week, count(*) AS flights FROM ontime WHERE year BETWEEN 2000 AND 2008 GROUP BY day_of_week ORDER BY flights DESC, day_of_week;
-- Q03 flights that left more than 10 minutes late per day of the week, 2000 to 2008
SELECT day_of_week, count(*) AS late FROM ontime WHERE dep_delay > 10 AND year BETWEEN 2000 AND 2008 GROUP BY day_of_week ORDER BY late DESC, day_of_week;
-- Q04 airports with the most late departures, 2000 to 2008
SELECT origin, count(*) AS late FROM ontime WHERE dep_delay > 10 AND year BETWEEN 2000 AND 2008 GROUP BY origin ORDER BY late DESC, origin LIMIT 10;
-- Q05 late departures per carrier in 2007
SELECT carrier, count(*) AS late FROM ontime WHERE dep_delay > 10 AND year = 2007 GROUP BY carrier ORDER BY late DESC, carrier;
-- Q06 share of late departures per carrier in 2007, per thousand
SELECT carrier, avg(CASE WHEN dep_delay > 10 THEN 1000.0 ELSE 0.0 END) AS late_per_1000 FROM ontime WHERE year = 2007 GROUP BY carrier ORDER BY late_per_1000 DESC, carrier;
-- Q07 share of late departures per carrier, 2000 to 2008, per thousand
SELECT carrier, avg(CASE WHEN dep_delay > 10 THEN 1000.0 ELSE 0.0 END) AS late_per_1000 FROM ontime WHERE year BETWEEN 2000 AND 2008 GROUP BY carrier ORDER BY late_per_1000 DESC, carrier;
-- Q08 share of late departures per year, per thousand
SELECT year, avg(CASE WHEN dep_delay > 10 THEN 1000.0 ELSE 0.0 END) AS late_per_1000 FROM ontime GROUP BY year ORDER BY year;
-- Q09 cities reached from the most other cities, 2000 to 2010
SELECT dest_city, count(DISTINCT origin_city) AS cities FROM ontime WHERE year BETWEEN 2000 AND 2010 GROUP BY dest_city ORDER BY cities DESC, dest_city LIMIT 10;
-- Q10 flights per year
SELECT year, count(*) AS flights FROM ontime GROUP BY year ORDER BY year;
-- Q11 weekday carriers with the most flights and how often they arrive late, outside Alaska, Hawaii and the territories, before 2010
SELECT min(year) AS first_year, max(year) AS last_year, carrier, count(*) AS flights, sum(CASE WHEN arr_delay_minutes > 30 THEN 1 ELSE 0 END) AS late, round(100.0 * sum(CASE WHEN arr_delay_minutes > 30 THEN 1 ELSE 0 END) / count(*), 2) AS late_percent FROM ontime WHERE day_of_week NOT IN (6, 7) AND origin_state NOT IN ('AK', 'HI', 'PR', 'VI') AND dest_state NOT IN ('AK', 'HI', 'PR', 'VI') AND flight_date < DATE '2010-01-01' GROUP BY carrier HAVING count(*) > 100000 AND max(year) > 1990 ORDER BY late_percent DESC, carrier LIMIT 1000;
