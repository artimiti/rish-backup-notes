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
UNINSTALL_SCRIPT="$SCRIPTS_DIR/uninstall.sh"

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

BLOCK_FILE="$(mktemp)"
TARGET_FILE="$(mktemp)"
trap 'rm -f -- "$BLOCK_FILE" "$TARGET_FILE"' EXIT

printf '%s\n' \
  'n  Заметка' \
  '  bash /root/rish/scripts/backup_note.sh "%f" "%d"' \
  '' >"$BLOCK_FILE"

# Вставить блок после пункта "Архивы и импорт БД" (после его пустой строки).
# Если пункт не найден — дописать в конец файла.
add_block() {
  local file="$1"

  awk -v blockfile="$BLOCK_FILE" '
    { line[NR] = $0 }
    (anchor == 0) && (/Архивы и импорт/ || /archive\.sh/) { anchor = NR }
    END {
      start = NR + 1
      if (anchor > 0) {
        for (i = anchor + 1; i <= NR; i++) {
          if (line[i] ~ /^[[:space:]]*$/) { start = i + 1; break }
        }
      }
      for (i = 1; i <= NR; i++) {
        if (i == start) { while ((getline l < blockfile) > 0) print l }
        print line[i]
      }
      if (start > NR) { while ((getline l < blockfile) > 0) print l }
    }
  ' "$file" >"$TARGET_FILE"

  cat -- "$TARGET_FILE" >"$file"
}

# 2. Резервная копия живого меню (один раз, не перезаписывается)
if [[ ! -f "$MENU_FILE.bak" ]]; then
  cp -p -- "$MENU_FILE" "$MENU_FILE.bak"
fi

# 3. Живое меню Midnight Commander
if grep -q 'backup_note\.sh' "$MENU_FILE"; then
  printf 'Пункт «Заметка» уже есть в %s — меню не изменено.\n' "$MENU_FILE"
else
  add_block "$MENU_FILE"
  grep -q 'backup_note\.sh' "$MENU_FILE" ||
    die "не удалось добавить пункт в ${MENU_FILE}. Восстановите файл из ${MENU_FILE}.bak."
fi

# 4. Шаблон локальных пунктов RISH: он дописывается к mc.menu при
#    переустановке/обновлении RISH, поэтому пункт не потеряется.
if [[ -f "$MENU_LOCAL" ]]; then
  if grep -q 'backup_note\.sh' "$MENU_LOCAL"; then
    printf 'Пункт «Заметка» уже есть в %s — файл не изменен.\n' "$MENU_LOCAL"
  else
    if [[ -s "$MENU_LOCAL" && -n "$(tail -c 1 -- "$MENU_LOCAL")" ]]; then
      printf '\n' >>"$MENU_LOCAL"
    fi
    printf '\n' >>"$MENU_LOCAL"
    cat -- "$BLOCK_FILE" >>"$MENU_LOCAL"
    printf 'Пункт «Заметка» добавлен в %s (сохранится при обновлении RISH).\n' "$MENU_LOCAL"
  fi
else
  printf 'Предупреждение: %s не найден. При переустановке RISH пункт в mc.menu может исчезнуть.\n' "$MENU_LOCAL" >&2
fi

printf '\nГотово.\n'
printf 'В Midnight Commander встаньте на архив (.sql.gz, .tar.gz, .sql, .gz, .zip) и нажмите F2 → «Заметка».\n'
printf 'Заметки хранятся в папке notes/ рядом с архивом.\n'
printf 'Удаление: bash /root/rish/scripts/uninstall.sh\n'
