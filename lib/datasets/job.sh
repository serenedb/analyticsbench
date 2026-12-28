prepare() {
    local base=https://github.com/duckdb/duckdb-data/releases/download/v1.0 t
    mkdir -p "$WORK/part0"
    for t in aka_name aka_title cast_info char_name comp_cast_type company_name company_type complete_cast info_type \
             keyword kind_type link_type movie_companies movie_info movie_info_idx movie_keyword movie_link name \
             person_info role_type title; do
        step "$t"
        fetch "$base/job_$t.parquet" "$WORK/part0/$t.parquet"
    done
}
