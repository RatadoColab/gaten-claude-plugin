#!/usr/bin/env bash
# Runs every tests/test-*.sh of the plugin and exits 1 when any of them fails.
# Usage: bash video-production/tests/run.sh

set -u

tests_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
failed=""
count=0

for t in "$tests_dir"/test-*.sh; do
  [ -f "$t" ] || continue
  count=$((count + 1))
  name=${t##*/}
  echo "== $name"
  if ! bash "$t"; then
    failed="$failed $name"
  fi
done

if [ "$count" -eq 0 ]; then
  echo "ERRO: nenhum teste em $tests_dir"; exit 2
fi
if [ -n "$failed" ]; then
  echo "FALHA:$failed"; exit 1
fi
echo "OK: $count arquivos de teste passaram"
exit 0
