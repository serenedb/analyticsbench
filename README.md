# AnalyticsBench

Analytical SQL benchmarks over many datasets, run in one way and with results in
one format: the set of [ClickHouse's versions benchmark](https://benchmark.clickhouse.com/versions/),
without ClickBench itself, which has [its own repository](https://github.com/serenedb/ClickBench).
Each system loads the same prepared data, then every query runs once cold, after
the system restarts and the page cache is dropped, and twice hot, as in
[SearchBench](https://github.com/serenedb/searchbench).

## Datasets

A dataset is a benchmark and, where it has sizes, its size: `tpch_sf10`,
`jsonbench_10m`, `job`.

| benchmark | dataset | tables | queries | data |
| --- | --- | ---: | ---: | --- |
| TPC-H | `tpch_sf<N>` | 8 | 22 | generated with `dbgen` |
| TPC-DS | `tpcds_sf<N>` | 24 | 99 | generated with `dsdgen` |
| Star Schema Benchmark | `ssb_sf<N>` | 1 | 13 | the flat table, derived from TPC-H's `dbgen` |
| Join Order Benchmark | `job` | 21 | 113 | a snapshot of IMDb, as DuckDB publishes it |
| JSONBench | `jsonbench_1m`, `10m`, `100m`, `1000m` | 1 | 5 | that many million Bluesky events |
| mgbench | `mgbench` | 3 | 18 | logs of servers, a web server and a smart building |
| on-time | `ontime`, `ontime_<year>-<year>` | 1 | 11 | US flights since 1987, or of these years |
| UK property prices | `uk` | 1 | 3 | HM Land Registry's sales since 1995 |
| NYC taxi | `taxi_<1..65>` | 1 | 4 | that many files of about 20 million trips, sampled across the years |
| Coffee shop | `coffeeshop_<N>m` | 3 | 17 | generated sales of a coffee chain, N million orders |

`lib/prepare` makes a dataset once, with `lib/datasets/<benchmark>.sh`, as
Parquet files in `$ANALYTICSBENCH_DATA_DIR/<dataset>/part<N>/<table>.parquet`,
which every system loads. The data is generated or converted by SereneDB's
`serenedb shell`; downloads are removed once converted.

The TPC-H, TPC-DS and SSB results are derived from the TPC specifications. They
are not audited and cannot be compared with published TPC results. TPC
Benchmark, TPC-H and TPC-DS are trademarks of the Transaction Processing
Performance Council. SSB's flat table has its schema, sizes and value ranges, but
is derived from `dbgen` rather than made by SSB's own generator.

## Run

```bash
cd serenedb
SERENED_BIN=/path/to/serened ANALYTICSBENCH_DATA_DIR=/path/to/data ANALYTICSBENCH_DATASET=ssb_sf10 ./benchmark.sh
# -> results/serenedb_ssb_sf10.json, and the rows of every query in results/serenedb_ssb_sf10.results.log
```

Dropping the page cache needs root or passwordless sudo; without it the cold
try runs hot and the driver says so. Preparing the data needs `curl`, and
`mgbench` also `xz`.

| variable | default | |
| --- | --- | --- |
| `ANALYTICSBENCH_DATA_DIR` | required | where prepared data is kept, one directory per dataset |
| `ANALYTICSBENCH_DATASET` | `tpch_sf1` | see Datasets |
| `ANALYTICSBENCH_TRIES` | `3` | tries per query: one cold, the rest hot |
| `ANALYTICSBENCH_RESTART` | `yes` | restart the system before a query's cold try, not only drop the cache |
| `ANALYTICSBENCH_QUERY_TIMEOUT` | `600` | seconds a hot try may take; a try that runs out is recorded at the limit |
| `ANALYTICSBENCH_COLD_TIMEOUT` | `ANALYTICSBENCH_QUERY_TIMEOUT` | the same for the cold try |
| `ANALYTICSBENCH_MACHINE` | none | the machine, such as `c6a.4xlarge`, recorded in the result and its file name |
| `ANALYTICSBENCH_RESULTS` | `results/<system>_<dataset>[_<machine>].json` | |
| `ANALYTICSBENCH_SHELL` | `serenedb` next to `SERENED_BIN` | the `serenedb` binary whose shell prepares the data |

## Adding a system

A system is a directory with `benchmark.sh`, which sets `ENGINE_NAME` and
`ENGINE_TAGS` and runs `../lib/benchmark.sh`, and these scripts, run from that
directory:

| script | does |
| --- | --- |
| `install` | sets the system up from scratch, without data |
| `start`, `stop` | start and stop it |
| `check` | exits 0 once it answers queries |
| `load` | loads every table of `$ANALYTICSBENCH_DATA_DIR` |
| `data-size` | prints the bytes the loaded data takes |
| `version` | prints the version that runs |
| `query` | runs the SQL on its stdin, prints the rows, and on the last line of stderr the seconds it took |

Its queries are `queries/<benchmark>.sql`, one query per line in the system's own
dialect, under a line `-- Q<n>` that may name the query's official number, such
as `-- Q17 job=6a` or `-- Q04 ssb=2.1`.

## Adding a benchmark

`lib/datasets/<benchmark>.sh` sets `SIZES`, a regular expression of the sizes the
benchmark takes, empty for none, and defines `prepare`, which writes
`$WORK/part<N>/<table>.parquet`. `prepare` has `shell` to run SQL in `$WORK`,
`fetch` to download a file into `$DOWNLOADS`, and `step` to report progress.
Each system adds `queries/<benchmark>.sql`.

## Results

`results/<system>_<dataset>_<machine>.json` has the format of SearchBench's
results, with the machine added:

```json
{
  "system": "SereneDB", "version": "26.12.1", "os": "Ubuntu 24.04.3 LTS", "date": "2026-12-27",
  "dataset": "tpch_sf10", "machine": "c6a.4xlarge", "tags": ["C++", "SereneDB", "Postgres-wire", "DuckDB-engine"],
  "load_time": 42.1, "data_size": 3987654321, "query_timeout": 600, "cold_timeout": 600,
  "result": [[0.91, 0.32, 0.31], [0.12, 0.05, 0.05]],
  "query_tags": [{"id": "Q01"}, {"id": "Q02"}]
}
```

`result` has a row per query in the order of the query file: the cold try, then
the hot ones, in seconds; `null` marks a try that failed. `load_time` is the
seconds `load` took, `data_size` what `data-size` printed after it.
