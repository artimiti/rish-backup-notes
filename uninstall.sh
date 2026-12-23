#!/usr/bin/env bash
# Remove the "Заметка" (backup notes) mod for RISH.
# Notes themselves (notes/*.txt) are never touched.
set -euo pipefail
umask 077

RISH_HOME="/root/rish"
SCRIPTS_DIR="$RISH_HOME/scripts"
MENU_FILE="/etc/mc/mc.menu"
MENU_LOCAL="$RISH_HOME/templates/mc.menu.local"
NOTE_SCRIPT="$SCRIPTS_DIR/backup_note.sh"
UNINSTALL_SCRIPT="$SCRIPTS_DIR/uninstall_backup_notes.sh"

die() { printf 'Удаление прервано: %s\n' "$*" >&2; exit 1; }

[[ ${EUID:-$(id -u)} -eq 0 ]] || die "запустите удаление от root."

TARGET_FILE="$(mktemp)"
trap 'rm -f -- "$TARGET_FILE"' EXIT

# Удалить пункт меню: строку запуска скрипта и её подпись «Заметка»,
# затем схлопнуть оставшиеся пустые строки.
remove_block() {
  local file="$1"

  [[ -f "$file" ]] || return 0
  grep -q 'backup_note\.sh' "$file" || return 0

  awk '
    { line[NR] = $0 }
    END {
      for (i = 1; i <= NR; i++) {
        if (line[i] ~ /backup_note\.sh/) {
          drop[i] = 1
          if (last) drop[last] = 1
        }
        if (line[i] !~ /^[[:space:]]*$/) last = i
      }
      n = 0
      skip_blank = 0
      for (i = 1; i <= NR; i++) {
        if (drop[i]) { skip_blank = 1; continue }
        if (skip_blank && line[i] ~ /^[[:space:]]*$/) continue
        skip_blank = 0
        out[++n] = line[i]
      }
      while (n > 0 && out[n] ~ /^[[:space:]]*$/) n--
      for (i = 1; i <= n; i++) print out[i]
    }
  ' "$file" >"$TARGET_FILE"

  cat -- "$TARGET_FILE" >"$file"
  printf 'Пункт «Заметка» удалён из %s.\n' "$file"
}

remove_block "$MENU_FILE"
remove_block "$MENU_LOCAL"

rm -f -- "$NOTE_SCRIPT"

printf 'Мод удалён.\n'
if [[ -f "$MENU_FILE.bak" ]]; then
  printf 'Резервная копия меню: %s.bak (создана при установке).\n' "$MENU_FILE"
else
  printf 'Резервной копии меню нет — мод ставился вручную.\n'
fi
printf 'Заметки в папках notes/ рядом с архивами сохранены.\n'

# Скрипт удаления удаляет и сам себя — последним действием.
[[ -f "$UNINSTALL_SCRIPT" ]] && rm -f -- "$UNINSTALL_SCRIPT"

exit 0
