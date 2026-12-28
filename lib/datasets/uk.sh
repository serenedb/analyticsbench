prepare() {
    local base=http://prod1.publicdata.landregistry.gov.uk.s3-website-eu-west-1.amazonaws.com
    mkdir -p "$WORK/part0"
    step "download"
    fetch "$base/pp-complete.csv" "$DOWNLOADS/pp-complete.csv"
    step "convert"
    shell "COPY (
        SELECT price, date_of_transfer::DATE AS date, split_part(postcode, ' ', 1) AS postcode1,
               split_part(postcode, ' ', 2) AS postcode2,
               CASE property_type WHEN 'T' THEN 'terraced' WHEN 'S' THEN 'semi-detached' WHEN 'D' THEN 'detached'
                                  WHEN 'F' THEN 'flat' ELSE 'other' END AS type,
               old_new = 'Y' AS is_new,
               CASE duration WHEN 'F' THEN 'freehold' WHEN 'L' THEN 'leasehold' ELSE 'unknown' END AS duration,
               paon AS addr1, saon AS addr2, street, locality, town, district, county
        FROM read_csv('$DOWNLOADS/pp-complete.csv', header = false, nullstr = '', columns = {
            'id': 'VARCHAR', 'price': 'BIGINT', 'date_of_transfer': 'TIMESTAMP', 'postcode': 'VARCHAR',
            'property_type': 'VARCHAR', 'old_new': 'VARCHAR', 'duration': 'VARCHAR', 'paon': 'VARCHAR',
            'saon': 'VARCHAR', 'street': 'VARCHAR', 'locality': 'VARCHAR', 'town': 'VARCHAR', 'district': 'VARCHAR',
            'county': 'VARCHAR', 'ppd_category': 'VARCHAR', 'record_status': 'VARCHAR'}))
        TO 'part0/uk_price_paid.parquet' (FORMAT parquet);"
}
