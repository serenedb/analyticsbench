#!/usr/bin/env bash
set -e

export ENGINE_NAME="SereneDB"
export ENGINE_TAGS='["C++","SereneDB","Postgres-wire","DuckDB-engine"]'

exec ../lib/benchmark.sh "$@"
