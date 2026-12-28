SIZES='sf[0-9]+(\.[0-9]+)?'

prepare() {
    local sf="${SIZE#sf}" parts part tables sql t
    tables=(customer lineitem nation orders part partsupp region supplier)
    parts=$(awk -v sf="$sf" 'BEGIN { p = int(sf / 10); if (p * 10 < sf) p++; print (p < 1 ? 1 : p) }')
    for (( part = 0; part < parts; part++ )); do
        mkdir -p "$WORK/part$part"
        sql="CALL dbgen(sf=$sf, children=$parts, step=$part);"
        (( parts == 1 )) && sql="CALL dbgen(sf=$sf);"
        for t in "${tables[@]}"; do
            sql+=" COPY $t TO 'part$part/$t.parquet' (FORMAT parquet);"
        done
        step "part $((part + 1)) of $parts"
        shell "$sql"
    done
}
