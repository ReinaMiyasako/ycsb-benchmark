#!/usr/bin/env bash

set -e

# 実験するレコード数
RECORD_SIZES=(1000 10000 100000 1000000)

# YCSB の場所
YCSB_DIR=~/YCSB

# このスクリプトが置いてあるディレクトリ（scripts）
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# プロジェクトのルート（nosql-newsql-benchmark）
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# CockroachDB 用ワークロード（readheavy をベースにして write-heavy パラメータを上書きする）
WORKLOAD_FILE="$PROJECT_DIR/ycsb-config/workload_crdb_readheavy.properties"

# 結果フォルダ
OUT_DIR="$PROJECT_DIR/results/cockroach/writeheavy"
mkdir -p "$OUT_DIR"

# YCSB ディレクトリへ移動
cd "$YCSB_DIR"

for RECORDS in "${RECORD_SIZES[@]}"; do
  echo "=== CockroachDB WRITE-HEAVY, recordcount=${RECORDS} ==="

  SIZE_LABEL="${RECORDS}"
  if [ "$RECORDS" -eq 1000 ]; then
    SIZE_LABEL="1k"
  elif [ "$RECORDS" -eq 10000 ]; then
    SIZE_LABEL="10k"
  elif [ "$RECORDS" -eq 100000 ]; then
    SIZE_LABEL="100k"
  elif [ "$RECORDS" -eq 1000000 ]; then
    SIZE_LABEL="1m"
  fi

  # 1) データ投入（load）
  ./bin/ycsb load jdbc \
    -cp /usr/share/java/postgresql.jar \
    -s \
    -P "$WORKLOAD_FILE" \
    -p db.driver=org.postgresql.Driver \
    -p db.url=jdbc:postgresql://localhost:26257/ycsb?sslmode=disable \
    -p db.user=root \
    -p db.passwd= \
    -p recordcount="$RECORDS" \
    -p operationcount="$RECORDS" \
    > "$OUT_DIR/${SIZE_LABEL}_load.txt"

  # 2) write-heavy で run（READ 10% / UPDATE 90%）
  ./bin/ycsb run jdbc \
    -cp /usr/share/java/postgresql.jar \
    -s \
    -P "$WORKLOAD_FILE" \
    -p db.driver=org.postgresql.Driver \
    -p db.url=jdbc:postgresql://localhost:26257/ycsb?sslmode=disable \
    -p db.user=root \
    -p db.passwd= \
    -p recordcount="$RECORDS" \
    -p operationcount="$RECORDS" \
    -p readproportion=0.1 \
    -p updateproportion=0.9 \
    -p insertproportion=0.0 \
    -p scanproportion=0.0 \
    > "$OUT_DIR/${SIZE_LABEL}.txt"
done

