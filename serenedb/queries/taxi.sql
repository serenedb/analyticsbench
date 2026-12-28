-- Q01
SELECT cab_type, count(*) FROM trips GROUP BY cab_type ORDER BY cab_type;
-- Q02
SELECT passenger_count, avg(total_amount) AS avg_total_amount FROM trips GROUP BY passenger_count ORDER BY passenger_count, avg_total_amount;
-- Q03
SELECT passenger_count, extract(YEAR FROM pickup_datetime) AS year, count(*) FROM trips GROUP BY passenger_count, year ORDER BY passenger_count, year;
-- Q04
SELECT passenger_count, extract(YEAR FROM pickup_datetime) AS year, round(trip_distance) AS distance, count(*) AS trips FROM trips GROUP BY passenger_count, year, distance ORDER BY passenger_count, year, distance, trips;
