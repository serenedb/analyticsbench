-- Q01 ssb=1.1
SELECT sum(lo_extendedprice * lo_discount) AS revenue FROM lineorder_flat WHERE extract(YEAR FROM lo_orderdate) = 1993 AND lo_discount BETWEEN 1 AND 3 AND lo_quantity < 25;
-- Q02 ssb=1.2
SELECT sum(lo_extendedprice * lo_discount) AS revenue FROM lineorder_flat WHERE lo_orderdate >= DATE '1994-01-01' AND lo_orderdate < DATE '1994-02-01' AND lo_discount BETWEEN 4 AND 6 AND lo_quantity BETWEEN 26 AND 35;
-- Q03 ssb=1.3
SELECT sum(lo_extendedprice * lo_discount) AS revenue FROM lineorder_flat WHERE extract(YEAR FROM lo_orderdate) = 1994 AND extract(WEEK FROM lo_orderdate) = 6 AND lo_discount BETWEEN 5 AND 7 AND lo_quantity BETWEEN 26 AND 35;
-- Q04 ssb=2.1
SELECT sum(lo_revenue) AS revenue, extract(YEAR FROM lo_orderdate) AS year, p_brand1 FROM lineorder_flat WHERE p_category = 'MFGR#12' AND s_region = 'AMERICA' GROUP BY year, p_brand1 ORDER BY year, p_brand1;
-- Q05 ssb=2.2
SELECT sum(lo_revenue) AS revenue, extract(YEAR FROM lo_orderdate) AS year, p_brand1 FROM lineorder_flat WHERE p_brand1 BETWEEN 'MFGR#2221' AND 'MFGR#2228' AND s_region = 'ASIA' GROUP BY year, p_brand1 ORDER BY year, p_brand1;
-- Q06 ssb=2.3
SELECT sum(lo_revenue) AS revenue, extract(YEAR FROM lo_orderdate) AS year, p_brand1 FROM lineorder_flat WHERE p_brand1 = 'MFGR#2239' AND s_region = 'EUROPE' GROUP BY year, p_brand1 ORDER BY year, p_brand1;
-- Q07 ssb=3.1
SELECT c_nation, s_nation, extract(YEAR FROM lo_orderdate) AS year, sum(lo_revenue) AS revenue FROM lineorder_flat WHERE c_region = 'ASIA' AND s_region = 'ASIA' AND lo_orderdate >= DATE '1992-01-01' AND lo_orderdate < DATE '1998-01-01' GROUP BY c_nation, s_nation, year ORDER BY year, revenue DESC;
-- Q08 ssb=3.2
SELECT c_city, s_city, extract(YEAR FROM lo_orderdate) AS year, sum(lo_revenue) AS revenue FROM lineorder_flat WHERE c_nation = 'UNITED STATES' AND s_nation = 'UNITED STATES' AND lo_orderdate >= DATE '1992-01-01' AND lo_orderdate < DATE '1998-01-01' GROUP BY c_city, s_city, year ORDER BY year, revenue DESC, c_city, s_city;
-- Q09 ssb=3.3
SELECT c_city, s_city, extract(YEAR FROM lo_orderdate) AS year, sum(lo_revenue) AS revenue FROM lineorder_flat WHERE c_city IN ('UNITED KI1', 'UNITED KI5') AND s_city IN ('UNITED KI1', 'UNITED KI5') AND lo_orderdate >= DATE '1992-01-01' AND lo_orderdate < DATE '1998-01-01' GROUP BY c_city, s_city, year ORDER BY year, revenue DESC;
-- Q10 ssb=3.4
SELECT c_city, s_city, extract(YEAR FROM lo_orderdate) AS year, sum(lo_revenue) AS revenue FROM lineorder_flat WHERE c_city IN ('UNITED KI1', 'UNITED KI5') AND s_city IN ('UNITED KI1', 'UNITED KI5') AND lo_orderdate >= DATE '1997-12-01' AND lo_orderdate < DATE '1998-01-01' GROUP BY c_city, s_city, year ORDER BY year, revenue DESC;
-- Q11 ssb=4.1
SELECT extract(YEAR FROM lo_orderdate) AS year, c_nation, sum(lo_revenue - lo_supplycost) AS profit FROM lineorder_flat WHERE c_region = 'AMERICA' AND s_region = 'AMERICA' AND p_mfgr IN ('MFGR#1', 'MFGR#2') GROUP BY year, c_nation ORDER BY year, c_nation;
-- Q12 ssb=4.2
SELECT extract(YEAR FROM lo_orderdate) AS year, s_nation, p_category, sum(lo_revenue - lo_supplycost) AS profit FROM lineorder_flat WHERE c_region = 'AMERICA' AND s_region = 'AMERICA' AND lo_orderdate >= DATE '1997-01-01' AND lo_orderdate < DATE '1999-01-01' AND p_mfgr IN ('MFGR#1', 'MFGR#2') GROUP BY year, s_nation, p_category ORDER BY year, s_nation, p_category;
-- Q13 ssb=4.3
SELECT extract(YEAR FROM lo_orderdate) AS year, s_city, p_brand1, sum(lo_revenue - lo_supplycost) AS profit FROM lineorder_flat WHERE s_nation = 'UNITED STATES' AND lo_orderdate >= DATE '1997-01-01' AND lo_orderdate < DATE '1999-01-01' AND p_category = 'MFGR#14' GROUP BY year, s_city, p_brand1 ORDER BY year, s_city, p_brand1;
