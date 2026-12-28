SIZES='sf[0-9]+(\.[0-9]+)?'

prepare() {
    local tables sql t
    tables=(call_center catalog_page catalog_returns catalog_sales customer customer_address
            customer_demographics date_dim household_demographics income_band inventory item promotion
            reason ship_mode store store_returns store_sales time_dim warehouse web_page web_returns
            web_sales web_site)
    mkdir -p "$WORK/part0"
    sql="CALL dsdgen(sf=${SIZE#sf});"
    for t in "${tables[@]}"; do
        sql+=" COPY $t TO 'part0/$t.parquet' (FORMAT parquet);"
    done
    step "generate"
    shell "$sql"
}
