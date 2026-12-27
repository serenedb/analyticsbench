# TPCBench

Benchmarks derived from TPC-H and TPC-DS, run the way
[ClickBench](https://github.com/ClickHouse/ClickBench) and
[SearchBench](https://github.com/serenedb/searchbench) run: each system loads the
same generated data, then every query runs once cold, after the system restarts
and the page cache is dropped, and twice hot.

These are not TPC-H or TPC-DS results. They are derived from the TPC-H and
TPC-DS specifications, are not audited and cannot be compared with published
TPC results. TPC Benchmark, TPC-H and TPC-DS are trademarks of the Transaction
Processing Performance Council.

## Datasets

A dataset is a benchmark and its scale factor: `tpch_sf1`, `tpch_sf10`,
`tpcds_sf100`. TPC-H has 22 queries over 8 tables, TPC-DS 99 queries over 24
tables. `lib/generate` makes the data once per dataset, as Parquet files under
`$TPCBENCH_DATA_DIR/<dataset>/part<N>/<table>.parquet`, with the `dbgen` and
`dsdgen` generators built into SereneDB's `serenedb shell`; TPC-H above scale
factor 10 is generated in parts of 10. Every system loads these files.

## Run

```bash
cd serenedb
SERENED_BIN=/path/to/serened TPCBENCH_DATA_DIR=/path/to/data TPCBENCH_DATASET=tpch_sf10 ./benchmark.sh
# -> results/serenedb_tpch_sf10.json, and the rows of every query in results/serenedb_tpch_sf10.results.log
```

Dropping the page cache needs root or passwordless sudo; without it the cold
try runs hot and the driver says so.

| variable | default | |
| --- | --- | --- |
| `TPCBENCH_DATA_DIR` | required | where the generated data is kept, one directory per dataset |
| `TPCBENCH_DATASET` | `tpch_sf1` | `tpch_sf<N>` or `tpcds_sf<N>` |
| `TPCBENCH_TRIES` | `3` | tries per query: one cold, the rest hot |
| `TPCBENCH_RESTART` | `yes` | restart the system before a query's cold try, not only drop the cache |
| `TPCBENCH_QUERY_TIMEOUT` | `600` | seconds a hot try may take; a try that runs out is recorded at the limit |
| `TPCBENCH_COLD_TIMEOUT` | `TPCBENCH_QUERY_TIMEOUT` | the same for the cold try |
| `TPCBENCH_MACHINE` | none | the machine, such as `c6a.4xlarge`, recorded in the result and its file name |
| `TPCBENCH_RESULTS` | `results/<system>_<dataset>[_<machine>].json` | |
| `TPCBENCH_GENERATOR` | `serenedb` next to `SERENED_BIN` | the `serenedb` binary whose shell generates the data |

## Adding a system

A system is a directory with `benchmark.sh`, which sets `ENGINE_NAME` and
`ENGINE_TAGS` and runs `../lib/benchmark.sh`, and these scripts, run from that
directory:

| script | does |
| --- | --- |
| `install` | sets the system up from scratch, without data |
| `start`, `stop` | start and stop it |
| `check` | exits 0 once it answers queries |
| `load` | loads every table of `$TPCBENCH_DATA_DIR` |
| `data-size` | prints the bytes the loaded data takes |
| `version` | prints the version that runs |
| `query` | runs the SQL on its stdin, prints the rows, and on the last line of stderr the seconds it took |

Its queries are `queries/tpch.sql` and `queries/tpcds.sql`, one query per line
under a `-- Qnn` line, in the system's own dialect.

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
