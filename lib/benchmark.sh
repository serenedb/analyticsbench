#!/usr/bin/env bash
set -euo pipefail

(( BASH_VERSINFO[0] >= 4 )) || { echo "ERROR: bash 4+ required" >&2; exit 1; }

: "${ENGINE_NAME:?ENGINE_NAME must be set by the benchmark.sh of the engine}"
: "${ENGINE_TAGS:=[\"$ENGINE_NAME\"]}"
: "${ANALYTICSBENCH_DATASET:=tpch_sf1}"
: "${ANALYTICSBENCH_DATA_DIR:?ANALYTICSBENCH_DATA_DIR must be set to a root data directory (no default)}"
: "${ANALYTICSBENCH_TRIES:=3}"
: "${ANALYTICSBENCH_RESTART:=yes}"
: "${ANALYTICSBENCH_QUERY_TIMEOUT:=600}"
: "${ANALYTICSBENCH_COLD_TIMEOUT:=$ANALYTICSBENCH_QUERY_TIMEOUT}"
: "${ANALYTICSBENCH_MACHINE:=}"

LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

ANALYTICSBENCH_BENCHMARK="${ANALYTICSBENCH_DATASET%%_*}"
ANALYTICSBENCH_SIZE="${ANALYTICSBENCH_DATASET#"$ANALYTICSBENCH_BENCHMARK"}"
ANALYTICSBENCH_SIZE="${ANALYTICSBENCH_SIZE#_}"
[[ -f "$LIB_DIR/datasets/$ANALYTICSBENCH_BENCHMARK.sh" ]] || {
    echo "ERROR: no benchmark $ANALYTICSBENCH_BENCHMARK in lib/datasets, there are:" \
         "$(cd "$LIB_DIR/datasets" && ls *.sh | sed 's/\.sh$//' | tr '\n' ' ')" >&2
    exit 1
}
ANALYTICSBENCH_DATA_DIR="${ANALYTICSBENCH_DATA_DIR%/}/${ANALYTICSBENCH_DATASET}"
: "${ANALYTICSBENCH_QUERIES:=queries/${ANALYTICSBENCH_BENCHMARK}.sql}"
: "${ANALYTICSBENCH_RESULTS:=results/${ENGINE_NAME,,}_${ANALYTICSBENCH_DATASET}${ANALYTICSBENCH_MACHINE:+_$ANALYTICSBENCH_MACHINE}.json}"
export ANALYTICSBENCH_DATASET ANALYTICSBENCH_BENCHMARK ANALYTICSBENCH_SIZE ANALYTICSBENCH_DATA_DIR

ts()   { date '+%Y-%m-%d %H:%M:%S'; }
log()  { printf '[%s] [INFO]  %s\n' "$(ts)" "$*" >&2; }
warn() { printf '[%s] [WARN]  %s\n' "$(ts)" "$*" >&2; }
die()  { printf '[%s] [ERROR] %s\n' "$(ts)" "$*" >&2; exit 1; }

command -v jq >/dev/null 2>&1 || die "missing required binary: jq"
[[ "$ANALYTICSBENCH_QUERY_TIMEOUT" =~ ^[0-9]+$ && "$ANALYTICSBENCH_COLD_TIMEOUT" =~ ^[0-9]+$ ]] \
    || die "ANALYTICSBENCH_QUERY_TIMEOUT and ANALYTICSBENCH_COLD_TIMEOUT must be whole seconds"

check_loop() {
    local i
    for i in $(seq 1 60); do
        ./check >/dev/null 2>&1 && return 0
        sleep 1
    done
    die "./check did not succeed within 60s"
}

wait_stopped() {
    local i
    for i in $(seq 1 60); do
        ./check >/dev/null 2>&1 || return 0
        sleep 1
    done
    warn "engine did not stop within 60s; proceeding anyway"
}

flush_caches() {
    sync
    if [[ -w /proc/sys/vm/drop_caches ]]; then
        echo 3 > /proc/sys/vm/drop_caches
    elif echo 3 | sudo -n tee /proc/sys/vm/drop_caches >/dev/null 2>&1; then
        :
    else
        warn "cannot drop /proc/sys/vm/drop_caches (no root, no NOPASSWD sudo): cold tries will run hot"
    fi
}

cold_cycle() {
    if [[ "$ANALYTICSBENCH_RESTART" != "yes" ]]; then
        flush_caches
        return 0
    fi
    ./stop >/dev/null 2>&1 || true
    wait_stopped
    flush_caches
    ./start >/dev/null 2>&1 || true
    check_loop
}

parse_timing() {
    printf '%s\n' "$1" \
        | tr '\r' '\n' \
        | grep -E '^[[:space:]]*[0-9]+(\.[0-9]+)?[[:space:]]*$' \
        | tail -n1 \
        | tr -d '[:space:]' || true
}

run_one_query() {
    local query="$1" id="$2"
    local i raw timing rows="-" err_out="" rc
    local results=()
    local stdout_file
    stdout_file=$(mktemp)

    cold_cycle

    for i in $(seq 1 "$ANALYTICSBENCH_TRIES"); do
        local cap="$ANALYTICSBENCH_QUERY_TIMEOUT"
        [[ $i -eq 1 ]] && cap="$ANALYTICSBENCH_COLD_TIMEOUT"
        local runner=(./query)
        if [[ "$cap" -gt 0 ]] && command -v timeout >/dev/null 2>&1; then
            runner=(timeout -k 10 "${cap}s" ./query)
        fi
        if raw=$(printf '%s\n' "$query" | "${runner[@]}" 2>&1 1>"$stdout_file"); then
            timing=$(parse_timing "$raw")
            [[ -z "$timing" ]] && timing="null"
            rows=$(printf '%s\n' "$raw" | grep -oE 'ANALYTICSBENCH_ROWS=[0-9]+' | tail -n1 | cut -d= -f2)
            if [[ -z "$rows" ]]; then
                rows=$(grep -c '' "$stdout_file" 2>/dev/null) || rows=0
            fi
        elif rc=$?; [[ "$cap" -gt 0 && ( $rc -eq 124 || $rc -eq 137 ) ]]; then
            timing="$cap"
            rows="timeout"
            warn "${id} try ${i}: exceeded ${cap}s, killed; recording ${cap}s"
        else
            timing="null"
            rows="err"
            err_out="$raw"
            printf '%s\n' "$raw" >&2
        fi
        results+=("$timing")

        if [[ "$rows" == "timeout" ]]; then
            while (( ${#results[@]} < ANALYTICSBENCH_TRIES )); do
                results+=("$ANALYTICSBENCH_QUERY_TIMEOUT")
            done
            warn "${id}: timed out on try ${i}, skipping the remaining tries"
            break
        fi
    done

    {
        printf '===== %s (rows: %s) =====\n%s\n----- result -----\n' "$id" "$rows" "$query"
        if [[ "$rows" == "err" ]]; then
            printf '%s\n' "$err_out"
        else
            cat "$stdout_file"
        fi
        printf '\n'
    } >> "$QUERY_LOG"
    rm -f "$stdout_file"
    log "    ${id}: rows=${rows}"

    local IFS=,
    printf '[%s]' "${results[*]}"
}

get_version() {
    [[ -x ./version ]] && (./version 2>/dev/null || echo unknown) || echo unknown
}

get_os_name() {
    if [[ -r /etc/os-release ]]; then
        awk -F= '$1=="PRETTY_NAME" { gsub(/"/, "", $2); print $2 }' /etc/os-release
    else
        uname -sr
    fi
}

write_json() {
    jq -n --arg system "$ENGINE_NAME" --arg version "$version" --arg os "$os_name" --arg date "$date_str" \
        --arg dataset "$ANALYTICSBENCH_DATASET" --arg machine "$ANALYTICSBENCH_MACHINE" --argjson tags "$ENGINE_TAGS" \
        --argjson load_time "$load_secs" --argjson data_size "$data_size" \
        --argjson query_timeout "$ANALYTICSBENCH_QUERY_TIMEOUT" --argjson cold_timeout "$ANALYTICSBENCH_COLD_TIMEOUT" \
        --argjson result "${result_json}]" --argjson query_tags "${qtags_json}]" \
        '{system: $system, version: $version, os: $os, date: $date, dataset: $dataset}
         + (if $machine == "" then {} else {machine: $machine} end)
         + {tags: $tags, load_time: $load_time, data_size: $data_size, query_timeout: $query_timeout,
            cold_timeout: $cold_timeout, result: $result, query_tags: $query_tags}' > "$1"
}

main() {
    log "engine     : $ENGINE_NAME"
    log "dataset    : $ANALYTICSBENCH_DATASET"
    log "data dir   : $ANALYTICSBENCH_DATA_DIR"
    log "queries    : $ANALYTICSBENCH_QUERIES"
    log "tries      : $ANALYTICSBENCH_TRIES (the first after a restart and dropped caches: $ANALYTICSBENCH_RESTART)"
    log "query cap  : ${ANALYTICSBENCH_COLD_TIMEOUT}s cold, ${ANALYTICSBENCH_QUERY_TIMEOUT}s warm"
    log "results    : $ANALYTICSBENCH_RESULTS"

    [[ -f "$ANALYTICSBENCH_QUERIES" ]] || die "queries file not found: $ANALYTICSBENCH_QUERIES"

    log "==> prepare"
    "${LIB_DIR}/prepare"

    log "==> install"
    ./install
    log "==> start"
    ./start >/dev/null 2>&1 || true
    check_loop

    local version os_name date_str
    version=$(get_version)
    os_name=$(get_os_name)
    date_str=$(date +%F)
    log "version: $version  os: $os_name  date: $date_str"

    log "==> load"
    local load_start load_end load_secs data_size
    load_start=$(date +%s.%N)
    ./load
    sync
    load_end=$(date +%s.%N)
    load_secs=$(awk -v s="$load_start" -v e="$load_end" 'BEGIN{printf "%.3f", e-s}')
    data_size=$(./data-size)
    log "load time: ${load_secs}s  data size: ${data_size} bytes"

    mkdir -p "$(dirname "$ANALYTICSBENCH_RESULTS")"
    QUERY_LOG="${ANALYTICSBENCH_RESULTS%.json}.results.log"
    : > "$QUERY_LOG"

    local result_json="[" qtags_json="[" id="" row
    local partial="${ANALYTICSBENCH_RESULTS%.json}.partial.json"
    write_json "$partial"

    while IFS= read -r query; do
        if [[ "$query" =~ ^[[:space:]]*--[[:space:]]*(Q[0-9]+) ]]; then
            id="${BASH_REMATCH[1]}"
            continue
        fi
        [[ -z "${query// }" || "$query" =~ ^[[:space:]]*-- ]] && continue
        [[ -n "$id" ]] || die "a query in $ANALYTICSBENCH_QUERIES has no '-- Qnn' line above it"
        log "==> ${id}: ${query:0:80}..."
        row=$(run_one_query "$query" "$id")
        log "    ${id} runs: $row"
        [[ "$result_json" == "[" ]] || { result_json+=","; qtags_json+=","; }
        result_json+="$row"
        qtags_json+=$(jq -nc --arg id "$id" '{id: $id}')
        id=""
        write_json "$partial"
    done < "$ANALYTICSBENCH_QUERIES"

    log "==> stop"
    ./stop >/dev/null 2>&1 || true

    write_json "$partial"
    mv "$partial" "$ANALYTICSBENCH_RESULTS"
    log "wrote $ANALYTICSBENCH_RESULTS"
}

main "$@"
