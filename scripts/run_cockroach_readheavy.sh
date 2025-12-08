#!/usr/bin/env bash

set -euo pipefail

# 実験するレコード数
RECORD_SIZES=(1000 10000 100000 1000000)

# パス設定
YCSB_DIR="$HOME/YCSB"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

WORKLOAD_FILE="$PROJECT_DIR/ycsb-config/workload_crdb_readheavy.properties"
OUT_DIR="$PROJECT_DIR/results/cockroach/readheavy"

# PostgreSQL JDBC ドライバ
DRIVER_JAR="$HOME/postgresql-42.7.3.jar"

# 結果フォルダ作成
mkdir -p "$OUT_DIR"

# YCSB へ移動
cd "$YCSB_DIR"

for RECORDS in "${RECORD_SIZES[@]}"; do
  # record 数 → ファイル名ラベル
  case "$RECORDS" in
    1000)   SIZE_LABEL="1k" ;;
    10000)  SIZE_LABEL="10k" ;;
    100000) SIZE_LABEL="100k" ;;
    1000000) SIZE_LABEL="1m" ;;
    *) SIZE_LABEL="${RECORDS}" ;;
  esac

  echo "=== CockroachDB READ-HEAVY, recordcount=${RECORDS} (${SIZE_LABEL}) ==="

  # 1. テーブルを毎回リセット（主キー重複エラーを防ぐ）
  cockroach sql --insecure --host=localhost:26257 -d ycsb \
    -e "TRUNCATE TABLE usertable;"

  # 2. データをロード（INSERT）
  ./bin/ycsb load jdbc -s \
    -P "$WORKLOAD_FILE" \
    -p recordcount="$RECORDS" \
    -p operationcount="$RECORDS" \
    -cp "$DRIVER_JAR" \
    > "$OUT_DIR/${SIZE_LABEL}_load.txt"

  # 3. Read-heavy ベンチマーク本番（run）
  ./bin/ycsb run jdbc -s \
    -P "$WORKLOAD_FILE" \
    -p recordcount="$RECORDS" \
    -p operationcount="$RECORDS" \
    -cp "$DRIVER_JAR" \
    > "$OUT_DIR/${SIZE_LABEL}.txt"

  echo "  -> finished ${SIZE_LABEL}"
done

echo "✅ All CockroachDB READ-HEAVY runs completed. Results: $OUT_DIR"

