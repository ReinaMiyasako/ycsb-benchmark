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

# ★ write-heavy 用の workload ファイルを指定 ★
WORKLOAD_FILE="$PROJECT_DIR/ycsb-config/workload_writeheavy.properties"

# ★ 結果の保存先フォルダ ★
OUT_DIR="$PROJECT_DIR/results/mongodb/writeheavy"

# 結果フォルダを作成
mkdir -p "$OUT_DIR"

# YCSB ディレクトリへ移動
cd "$YCSB_DIR"

for RECORDS in "${RECORD_SIZES[@]}"; do
  echo "=== MongoDB WRITE-HEAVY, recordcount=${RECORDS} ==="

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

  # データロード
  ./bin/ycsb load mongodb -s \
    -P "$WORKLOAD_FILE" \
    -p recordcount="$RECORDS" \
    -p mongodb.url=mongodb://127.0.0.1:27017/ycsb \
    > "$OUT_DIR/${SIZE_LABEL}_load.txt"

  # ベンチマーク実行（write-heavy）
  ./bin/ycsb run mongodb -s \
    -P "$WORKLOAD_FILE" \
    -p recordcount="$RECORDS" \
    -p operationcount="$RECORDS" \
    -p mongodb.url=mongodb://127.0.0.1:27017/ycsb \
    > "$OUT_DIR/${SIZE_LABEL}.txt"
done

