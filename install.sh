#!/usr/bin/env bash
# Install the "Заметка" (backup notes) mod for RISH.
# The installer is safe to run again: it updates the scripts and does not
# duplicate the mc.menu entry.
set -euo pipefail
umask 077

SRC_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
RISH_HOME="/root/rish"
SCRIPTS_DIR="$RISH_HOME/scripts"
MENU_FILE="/etc/mc/mc.menu"
MENU_LOCAL="$RISH_HOME/templates/mc.menu.local"
NOTE_SCRIPT="$SCRIPTS_DIR/backup_note.sh"
UNINSTALL_SCRIPT="$SCRIPTS_DIR/uninstall_backup_notes.sh"

die() { printf 'Установка прервана: %s\n' "$*" >&2; exit 1; }

[[ ${EUID:-$(id -u)} -eq 0 ]] || die "запустите установку от root."
[[ -d "$SCRIPTS_DIR" ]] || die "каталог ${SCRIPTS_DIR} не найден. Установлен ли RISH?"
[[ -f "$SRC_DIR/backup_note.sh" ]] || die "рядом с install.sh нет файла backup_note.sh."
[[ -f "$MENU_FILE" ]] || die "файл ${MENU_FILE} не найден. Установлен ли Midnight Commander?"
command -v mcedit >/dev/null 2>&1 ||
  printf 'Предупреждение: mcedit не найден, редактирование заметок будет недоступно.\n' >&2

# 1. Скрипты мода
install -m 700 -- "$SRC_DIR/backup_note.sh" "$NOTE_SCRIPT"
if [[ -f "$SRC_DIR/uninstall.sh" ]]; then
  install -m 700 -- "$SRC_DIR/uninstall.sh" "$UNINSTALL_SCRIPT"
fi
# Удалить устаревший общий uninstall.sh предыдущих версий мода (только свой).
if [[ -f "$SCRIPTS_DIR/uninstall.sh" ]] &&
  grep -q 'Remove the "Заметка" (backup notes) mod for RISH' "$SCRIPTS_DIR/uninstall.sh"; then
  rm -f -- "$SCRIPTS_DIR/uninstall.sh"
fi

BLOCK_FILE="$(mktemp)"
TARGET_FILE="$(mktemp)"
trap 'rm -f -- "$BLOCK_FILE" "$TARGET_FILE"' EXIT

printf '%s\n' \
  'n  Заметка' \
  '  bash /root/rish/scripts/backup_note.sh "%f" "%d"' \
  '' >"$BLOCK_FILE"

# Убрать ранее добавленный блок: строку запуска, её подпись и опустевшие
# пустые строки. Нужно, чтобы при обновлении переставить пункт в конец.
drop_block() {
  local file="$1"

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
}

# Дописать блок в самый конец файла, отделив его пустой строкой.
append_block() {
  local file="$1"

  if [[ -s "$file" && -n "$(tail -c 1 -- "$file")" ]]; then
    printf '\n' >>"$file"
  fi
  if [[ -s "$file" && -n "$(tail -n 1 -- "$file")" ]]; then
    printf '\n' >>"$file"
  fi
  cat -- "$BLOCK_FILE" >>"$file"
}

# 2. Резервная копия живого меню (один раз, не перезаписывается)
if [[ ! -f "$MENU_FILE.bak" ]]; then
  cp -p -- "$MENU_FILE" "$MENU_FILE.bak"
fi

# 3. Живое меню Midnight Commander: пункт всегда последним.
if grep -q 'backup_note\.sh' "$MENU_FILE"; then
  drop_block "$MENU_FILE"
fi
append_block "$MENU_FILE"
grep -q 'backup_note\.sh' "$MENU_FILE" ||
  die "не удалось добавить пункт в ${MENU_FILE}. Восстановите файл из ${MENU_FILE}.bak."
printf 'Пункт «Заметка» добавлен в конец %s.\n' "$MENU_FILE"

# 4. Шаблон локальных пунктов RISH: он дописывается к mc.menu при
#    переустановке/обновлении RISH, поэтому пункт не потеряется.
if [[ -f "$MENU_LOCAL" ]]; then
  if grep -q 'backup_note\.sh' "$MENU_LOCAL"; then
    drop_block "$MENU_LOCAL"
  fi
  append_block "$MENU_LOCAL"
  printf 'Пункт «Заметка» добавлен в конец %s (сохранится при обновлении RISH).\n' "$MENU_LOCAL"
else
  printf 'Предупреждение: %s не найден. При переустановке RISH пункт в mc.menu может исчезнуть.\n' "$MENU_LOCAL" >&2
fi

printf '\nГотово.\n'
printf 'В Midnight Commander встаньте на архив (.sql.gz, .tar.gz, .sql, .gz, .zip) и нажмите F2 → «Заметка».\n'
printf 'Заметки хранятся в папке notes/ рядом с архивом.\n'
printf 'Удаление: bash /root/rish/scripts/uninstall_backup_notes.sh\n'
