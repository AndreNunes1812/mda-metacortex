#!/usr/bin/env bash
# Falha se o dashboard (ou um arquivo extra) tentar escrever no cluster.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [ "$#" -gt 0 ]; then
  TARGETS=("$@")
else
  TARGETS=("$ROOT/src" "$ROOT/scripts")
fi

PATTERN='kubectl[[:space:]]+(apply|delete|create|replace|patch|scale|edit|exec|drain|cordon|uncordon|rollout[[:space:]]+restart)'

hits=0
for TARGET in "${TARGETS[@]}"; do
  if grep -REn "$PATTERN" "$TARGET" \
    --include='*.py' --include='*.sh' --include='*.js' --include='*.html' --include='*.rb' \
    >/tmp/readonly-hits.txt 2>/dev/null; then
    echo "escrita no cluster encontrada em $TARGET:" >&2
    cat /tmp/readonly-hits.txt >&2
    hits=1
  fi
done
if [ "$hits" -eq 1 ]; then
  exit 1
fi

# do_POST que só devolve 405 é o contrato de leitura, não mutação.
echo "somente leitura: ok"
exit 0
