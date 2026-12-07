#!/usr/bin/env bash
set -euo pipefail

ACCESS_LOG="${1:-/var/log/nginx/access.log}"
[[ -r "$ACCESS_LOG" ]] || { echo "Ошибка: лог не найден: $ACCESS_LOG" >&2; exit 1; }

ATTACK_REGEX='(\.\./|%2e%2e|union([[:space:]]|%20)+select|<script|%3cscript|/etc/passwd|sleep\([0-9]+\))'

echo "=== Подозрительные запросы (SQLi / XSS / Traversal) ==="
grep -Ei "$ATTACK_REGEX" "$ACCESS_LOG" \
  | sed -En 's/^([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+).*"(GET|POST|PUT|DELETE) ([^ ]+) HTTP\/[0-9.]+" ([0-9]{3}).*/\1 \2 \4 \3/p' \
  | awk '{ip[$1]++; print "  " $0} END {
      print "\n--- Топ атакующих IP ---"
      for (k in ip) printf "  %-16s %d запросов\n", k, ip[k]
    }'

echo -e "\n=== Топ-5 IP по ошибкам 4xx/5xx ==="
awk '$9 ~ /^[45][0-9]{2}$/ {cnt[$1]++} END {for (i in cnt) print cnt[i], i}' "$ACCESS_LOG" \
  | sort -rn | head -n 5 | awk '{printf "  %-16s %d ошибок\n", $2, $1}'