prepare() {
    local base=https://datasets.clickhouse.com i columns
    mkdir -p "$WORK/part0"
    for i in 1 2 3; do
        case "$i" in
            1) columns="'log_time': 'TIMESTAMP', 'machine_name': 'VARCHAR', 'machine_group': 'VARCHAR', 'cpu_idle': 'FLOAT',
                        'cpu_nice': 'FLOAT', 'cpu_system': 'FLOAT', 'cpu_user': 'FLOAT', 'cpu_wio': 'FLOAT', 'disk_free': 'FLOAT',
                        'disk_total': 'FLOAT', 'part_max_used': 'FLOAT', 'load_fifteen': 'FLOAT', 'load_five': 'FLOAT',
                        'load_one': 'FLOAT', 'mem_buffers': 'FLOAT', 'mem_cached': 'FLOAT', 'mem_free': 'FLOAT',
                        'mem_shared': 'FLOAT', 'swap_free': 'FLOAT', 'bytes_in': 'FLOAT', 'bytes_out': 'FLOAT'" ;;
            2) columns="'log_time': 'TIMESTAMP', 'client_ip': 'VARCHAR', 'request': 'VARCHAR', 'status_code': 'SMALLINT',
                        'object_size': 'BIGINT'" ;;
            3) columns="'log_time': 'TIMESTAMP', 'device_id': 'VARCHAR', 'device_name': 'VARCHAR', 'device_type': 'VARCHAR',
                        'device_floor': 'SMALLINT', 'event_type': 'VARCHAR', 'event_unit': 'VARCHAR', 'event_value': 'FLOAT'" ;;
        esac
        step "logs$i"
        fetch "$base/mgbench$i.csv.xz" "$DOWNLOADS/mgbench$i.csv.xz"
        xz -dc "$DOWNLOADS/mgbench$i.csv.xz" > "$DOWNLOADS/mgbench$i.csv"
        shell "COPY (SELECT * FROM read_csv('$DOWNLOADS/mgbench$i.csv', header = true, columns = {$columns}))
                   TO 'part0/logs$i.parquet' (FORMAT parquet);"
        rm -f "$DOWNLOADS/mgbench$i.csv"
    done
}
