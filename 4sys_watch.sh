#!/usr/bin/env bash
set -euo pipefail

DISK_THRESHOLD="${1:-85}"

echo "=== Проверка дисков (порог: ${DISK_THRESHOLD}%) ==="
while read -r line; do
  if [[ "$line" =~ ^(/dev/(sd|nvme|vd|xvd)[a-z0-9p]+)[[:space:]]+[^[:space:]]+[[:space:]]+[^[:space:]]+[[:space:]]+[^[:space:]]+[[:space:]]+([0-9]{1,3})%[[:space:]]+(.+)$ ]]; then
    dev="${BASH_REMATCH[1]}"
    usage="${BASH_REMATCH[3]}"
    mount="${BASH_REMATCH[4]}"
    if (( usage >= DISK_THRESHOLD )); then
      echo "[ALERT] $dev ($mount) заполнен на ${usage}%" >&2
    else
      echo "[OK]    $dev ($mount) — ${usage}%"
    fi
  fi
done < <(df -hP)

echo -e "\n=== Топ-5 процессов по RAM ==="
ps aux --sort=-%mem \
  | awk 'NR>1 && $4 ~ /^[0-9]+\.[0-9]+$/ {printf "  PID %-6s USER %-10s RAM %4s%%  CMD %s\n", $2, $1, $4, $11}' \
  | head -n 5