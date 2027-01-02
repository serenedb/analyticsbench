SIZES='|(19(8[7-9]|9[0-9])|20([01][0-9]|2[0-2]))-(19(8[7-9]|9[0-9])|20([01][0-9]|2[0-2]))'

prepare() {
    local base=https://clickhouse-public-datasets.s3.amazonaws.com/ontime/csv_by_year from="${SIZE%-*}" to="${SIZE#*-}" y
    for (( y = ${from:-1987}; y <= ${to:-2022}; y++ )); do
        mkdir -p "$WORK/part$y"
        step "$y"
        fetch "$base/$y.csv.gz" "$DOWNLOADS/$y.csv.gz"
        shell "COPY (
            SELECT \"Year\"::SMALLINT AS year, \"Month\"::TINYINT AS month, \"DayOfWeek\"::TINYINT AS day_of_week,
                   \"FlightDate\"::DATE AS flight_date, \"Reporting_Airline\" AS carrier, \"Origin\" AS origin,
                   \"OriginCityName\" AS origin_city, \"OriginState\" AS origin_state, \"Dest\" AS dest,
                   \"DestCityName\" AS dest_city, \"DestState\" AS dest_state,
                   nullif(\"DepDelay\", '')::DOUBLE::INTEGER AS dep_delay,
                   nullif(\"ArrDelayMinutes\", '')::DOUBLE::INTEGER AS arr_delay_minutes
            FROM read_csv('$DOWNLOADS/$y.csv.gz', header = true, all_varchar = true, encoding = 'latin-1'))
            TO 'part$y/ontime.parquet' (FORMAT parquet);"
        rm -f "$DOWNLOADS/$y.csv.gz"
    done
}
