#!/usr/bin/env bash
set -euo pipefail

CONF_FILE="${1:?Укажите путь к файлу конфигурации}"
BACKUP_FILE="${CONF_FILE}.bak.$(date '+%Y%m%d_%H%M%S')"
TMP_FILE="$(mktemp)"

cp "$CONF_FILE" "$BACKUP_FILE"
echo "Создан бэкап: $BACKUP_FILE"

sed -E '/^[[:space:]]*(#|$)/d; s/^[[:space:]]*([A-Z0-9_]+)[[:space:]]*=[[:space:]]*(.*)[[:space:]]*$/\1=\2/' "$CONF_FILE" > "$TMP_FILE"

validate_line() {
  local key="$1" val="$2"
  [[ "$key" =~ ^[A-Z][A-Z0-9_]{1,31}$ ]] || return 1
  if [[ "$key" =~ _PORT$ ]]; then
    [[ "$val" =~ ^([1-9][0-9]{0,3}|[1-5][0-9]{4}|6[0-4][0-9]{3}|65[0-4][0-9]{2}|655[0-2][0-9]|6553[0-5])$ ]] || return 1
  elif [[ "$key" =~ ^(ENABLE_|DEBUG) ]]; then
    [[ "$val" =~ ^(true|false|yes|no|0|1)$ ]] || return 1
  fi
}

line_no=0
errors=0
while IFS='=' read -r key val; do
  ((line_no++)) || true
  if ! validate_line "$key" "${val:-}"; then
    echo "Ошибка в строке $line_no: ${key}=${val:-}" >&2
    ((errors++)) || true
  fi
done < "$TMP_FILE"

if (( errors > 0 )); then
  rm -f "$TMP_FILE"
  cp "$BACKUP_FILE" "$CONF_FILE"
  echo "Найдено ошибок: $errors. Выполнен откат к $BACKUP_FILE" >&2
  exit 1
fi

mv "$TMP_FILE" "$CONF_FILE"
echo "Конфигурация очищена и прошла проверку."