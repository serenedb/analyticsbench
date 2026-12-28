SIZES='sf[1-9][0-9]*'

prepare() {
    local sf="${SIZE#sf}" parts part tpch="$DOWNLOADS/tpch" sql t
    local customers=$(( 30000 * sf )) suppliers=$(( 2000 * sf )) products
    products=$(awk -v sf="$sf" 'BEGIN { n = 0; for (x = sf; x >= 2; x /= 2) n++; print 200000 * (1 + n) }')
    parts=$(( (sf + 9) / 10 ))
    for (( part = 0; part < parts; part++ )); do
        mkdir -p "$tpch/part$part"
        sql="CALL dbgen(sf=$sf, children=$parts, step=$part);"
        (( parts == 1 )) && sql="CALL dbgen(sf=$sf);"
        for t in customer lineitem nation orders part region supplier; do
            sql+=" COPY $t TO '$tpch/part$part/$t.parquet' (FORMAT parquet);"
        done
        step "TPC-H part $((part + 1)) of $parts"
        shell "$sql"
    done
    step "dimensions"
    shell "
        CREATE TABLE nation AS SELECT n.n_nationkey, n.n_name AS nation, r.r_name AS region
            FROM read_parquet('$tpch/part0/nation.parquet') n JOIN read_parquet('$tpch/part0/region.parquet') r
              ON n.n_regionkey = r.r_regionkey;
        CREATE TABLE place AS SELECT n_nationkey, nation, region,
            rpad(left(nation, 9), 9, ' ') || digit::VARCHAR AS city, digit FROM nation, range(10) AS d(digit);
        COPY (SELECT c_custkey, c_name, c_address, p.city AS c_city, p.nation AS c_nation, p.region AS c_region, c_phone,
                     c_mktsegment
              FROM read_parquet('$tpch/part*/customer.parquet') c
              JOIN place p ON p.n_nationkey = c.c_nationkey AND p.digit = hash(c_custkey) % 10
              WHERE c_custkey <= $customers) TO '$DOWNLOADS/customer.parquet' (FORMAT parquet);
        COPY (SELECT s_suppkey, s_name, s_address, p.city AS s_city, p.nation AS s_nation, p.region AS s_region, s_phone
              FROM read_parquet('$tpch/part*/supplier.parquet') s
              JOIN place p ON p.n_nationkey = s.s_nationkey AND p.digit = hash(s_suppkey) % 10
              WHERE s_suppkey <= $suppliers) TO '$DOWNLOADS/supplier.parquet' (FORMAT parquet);
        COPY (SELECT p_partkey, p_name, 'MFGR#' || right(p_mfgr, 1) AS p_mfgr,
                     'MFGR#' || right(p_brand, 2) AS p_category,
                     'MFGR#' || right(p_brand, 2) || lpad((hash(p_partkey) % 40 + 1)::VARCHAR, 2, '0') AS p_brand1,
                     split_part(p_name, ' ', 1) AS p_color, p_type, p_size, p_container, p_retailprice
              FROM read_parquet('$tpch/part*/part.parquet')
              WHERE p_partkey <= $products) TO '$DOWNLOADS/part.parquet' (FORMAT parquet);"
    for (( part = 0; part < parts; part++ )); do
        mkdir -p "$WORK/part$part"
        step "flat table, part $((part + 1)) of $parts"
        shell "COPY (
            SELECT o.o_orderkey AS lo_orderkey, l.l_linenumber AS lo_linenumber, c.c_custkey AS lo_custkey,
                   p.p_partkey AS lo_partkey, s.s_suppkey AS lo_suppkey, o.o_orderdate AS lo_orderdate,
                   o.o_orderpriority AS lo_orderpriority, o.o_shippriority AS lo_shippriority,
                   l.l_quantity::INTEGER AS lo_quantity, l.l_extendedprice::BIGINT AS lo_extendedprice,
                   o.o_totalprice::BIGINT AS lo_ordtotalprice, (l.l_discount * 100)::INTEGER AS lo_discount,
                   (l.l_extendedprice * (1 - l.l_discount))::BIGINT AS lo_revenue,
                   (p.p_retailprice * 6 / 10)::BIGINT AS lo_supplycost, (l.l_tax * 100)::INTEGER AS lo_tax,
                   l.l_commitdate AS lo_commitdate, l.l_shipmode AS lo_shipmode,
                   c.c_name, c.c_address, c.c_city, c.c_nation, c.c_region, c.c_phone, c.c_mktsegment,
                   s.s_name, s.s_address, s.s_city, s.s_nation, s.s_region, s.s_phone,
                   p.p_name, p.p_mfgr, p.p_category, p.p_brand1, p.p_color, p.p_type, p.p_size, p.p_container
            FROM read_parquet('$tpch/part$part/lineitem.parquet') l
            JOIN read_parquet('$tpch/part$part/orders.parquet') o ON o.o_orderkey = l.l_orderkey
            JOIN read_parquet('$DOWNLOADS/customer.parquet') c ON c.c_custkey = (o.o_custkey - 1) % $customers + 1
            JOIN read_parquet('$DOWNLOADS/supplier.parquet') s ON s.s_suppkey = (l.l_suppkey - 1) % $suppliers + 1
            JOIN read_parquet('$DOWNLOADS/part.parquet') p ON p.p_partkey = (l.l_partkey - 1) % $products + 1)
            TO 'part$part/lineorder_flat.parquet' (FORMAT parquet);"
    done
}
