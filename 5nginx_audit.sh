#!/usr/bin/env bash
set -euo pipefail

PASSWD_FILE="${1:-/etc/passwd}"
SHADOW_FILE="${2:-/etc/shadow}"

echo "=== Аудит учётных записей ($PASSWD_FILE) ==="
while IFS=':' read -r user _ uid _ _ _ shell; do
  if [[ "$uid" == "0" && "$user" != "root" ]]; then
    echo "[ALERT] Не-root пользователь с UID 0: $user" >&2
  fi

  if [[ "$uid" =~ ^[1-9][0-9]{3,}$ && "$shell" =~ /(bash|zsh|sh|fish)$ ]]; then
    if [[ ! "$user" =~ ^[a-z_][a-z0-9_-]{2,31}$ ]]; then
      echo "[WARN]  Нестандартное имя: $user (UID=$uid)" >&2
    else
      echo "[OK]    Активный пользователь: $user (UID=$uid, shell=$shell)"
    fi
  fi
done < "$PASSWD_FILE"

echo -e "\n=== Проверка пустых паролей ($SHADOW_FILE) ==="
if [[ -r "$SHADOW_FILE" ]]; then
  awk -F':' '$2 ~ /^$/ {print "[ALERT] Пустой пароль у пользователя: " $1}' "$SHADOW_FILE"
else
  echo "Нет прав на чтение $SHADOW_FILE (запустите с sudo)." >&2
fi