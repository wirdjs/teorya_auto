#!/usr/bin/env bash
set -euo pipefail

LOG_FILE="${1:-/var/log/auth.log}"
THRESHOLD="${2:-5}"
DRY_RUN="${DRY_RUN:-1}"

[[ -r "$LOG_FILE" ]] || { echo "Ошибка: файл недоступен: $LOG_FILE" >&2; exit 1; }

is_valid_ipv4() {
  local octet='(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)'
  [[ "$1" =~ ^${octet}\.${octet}\.${octet}\.${octet}$ ]]
}

grep -Eo 'Failed password for (invalid user )?[A-Za-z0-9._-]+ from ([0-9]{1,3}\.){3}[0-9]{1,3}' "$LOG_FILE" \
  | awk '{print $NF}' \
  | sort | uniq -c \
  | awk -v limit="$THRESHOLD" '$1 >= limit {print $2, $1}' \
  | while read -r ip count; do
      if is_valid_ipv4 "$ip"; then
        if [[ "$DRY_RUN" -eq 1 ]]; then
          echo "[DRY-RUN] Блокировка $ip ($count попыток): iptables -A INPUT -s $ip -j DROP"
        else
          iptables -C INPUT -s "$ip" -j DROP 2>/dev/null || iptables -A INPUT -s "$ip" -j DROP
          echo "[BAN] Заблокирован IP $ip ($count попыток)"
        fi
      fi
    done