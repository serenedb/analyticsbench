SIZES='[1-9]|[1-5][0-9]|6[0-5]'

prepare() {
    local base=https://blobs.duckdb.org/data/nyc-taxi-dataset files="$SIZE" i file
    local names=(xaa xag xam xas xay xbe xbk xbq xbw xcc xci xab xah xan xat xaz xbf xbl xbr xbx xcd xcj xac xai xao
                 xau xba xbg xbm xbs xby xce xck xad xaj xap xav xbb xbh xbn xbt xbz xcf xcl xae xak xaq xaw xbc xbi
                 xbo xbu xca xcg xcm xaf xal xar xax xbd xbj xbp xbv xcb xch)
    for (( i = 1; i <= files; i++ )); do
        file="trips_${names[i - 1]}.csv.gz"
        mkdir -p "$WORK/part$i"
        step "file $i of $files"
        fetch "$base/$file" "$DOWNLOADS/$file"
        shell "COPY (SELECT cab_type::VARCHAR AS cab_type, passenger_count, total_amount, pickup_datetime, trip_distance
                   FROM read_csv('$DOWNLOADS/$file', header = false, nullstr = '', columns = {
                       'trip_id': 'BIGINT', 'vendor_id': 'VARCHAR', 'pickup_datetime': 'TIMESTAMP',
                       'dropoff_datetime': 'TIMESTAMP', 'store_and_fwd_flag': 'VARCHAR', 'rate_code_id': 'BIGINT',
                       'pickup_longitude': 'DOUBLE', 'pickup_latitude': 'DOUBLE', 'dropoff_longitude': 'DOUBLE',
                       'dropoff_latitude': 'DOUBLE', 'passenger_count': 'BIGINT', 'trip_distance': 'DOUBLE',
                       'fare_amount': 'DOUBLE', 'extra': 'DOUBLE', 'mta_tax': 'DOUBLE', 'tip_amount': 'DOUBLE',
                       'tolls_amount': 'DOUBLE', 'ehail_fee': 'DOUBLE', 'improvement_surcharge': 'DOUBLE',
                       'total_amount': 'DOUBLE', 'payment_type': 'VARCHAR', 'trip_type': 'VARCHAR', 'pickup': 'VARCHAR',
                       'dropoff': 'VARCHAR', 'cab_type': 'VARCHAR', 'precipitation': 'BIGINT', 'snow_depth': 'BIGINT',
                       'snowfall': 'BIGINT', 'max_temperature': 'BIGINT', 'min_temperature': 'BIGINT',
                       'average_wind_speed': 'BIGINT', 'pickup_nyct2010_gid': 'BIGINT', 'pickup_ctlabel': 'VARCHAR',
                       'pickup_borocode': 'BIGINT', 'pickup_boroname': 'VARCHAR', 'pickup_ct2010': 'VARCHAR',
                       'pickup_boroct2010': 'BIGINT', 'pickup_cdeligibil': 'VARCHAR', 'pickup_ntacode': 'VARCHAR',
                       'pickup_ntaname': 'VARCHAR', 'pickup_puma': 'VARCHAR', 'dropoff_nyct2010_gid': 'BIGINT',
                       'dropoff_ctlabel': 'VARCHAR', 'dropoff_borocode': 'BIGINT', 'dropoff_boroname': 'VARCHAR',
                       'dropoff_ct2010': 'VARCHAR', 'dropoff_boroct2010': 'VARCHAR', 'dropoff_cdeligibil': 'VARCHAR',
                       'dropoff_ntacode': 'VARCHAR', 'dropoff_ntaname': 'VARCHAR', 'dropoff_puma': 'VARCHAR'}))
               TO 'part$i/trips.parquet' (FORMAT parquet);"
        rm -f "$DOWNLOADS/$file"
    done
}
