SIZES='1m|10m|100m|1000m'

prepare() {
    local base=https://clickhouse-public-datasets.s3.amazonaws.com/bluesky files="${SIZE%m}" i file
    for (( i = 1; i <= files; i++ )); do
        file=$(printf 'file_%04d.json.gz' "$i")
        mkdir -p "$WORK/part$i"
        step "file $i of $files"
        fetch "$base/$file" "$DOWNLOADS/$file"
        shell "COPY (SELECT json AS j FROM read_ndjson_objects('$DOWNLOADS/$file', ignore_errors = true,
                   maximum_object_size = 104857600)) TO 'part$i/bluesky.parquet' (FORMAT parquet);"
        rm -f "$DOWNLOADS/$file"
    done
}
