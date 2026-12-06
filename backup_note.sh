#!/usr/bin/env bash

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
WHITE='\033[0m'

RISH_WINDOWS="/root/rish/windows.sh"
if [[ ! -r "$RISH_WINDOWS" ]]; then
  echo "Не найден ${RISH_WINDOWS}. Скрипт запускается из меню RISH."
  exit 1
fi

# shellcheck source=/dev/null
source "$RISH_WINDOWS"

file_name="$1"
directory="$2"
directory="${directory%/}"
file_name="$(basename -- "$file_name")"

fail() {
  echo -e "$1"
  vertical_menu "current" 2 0 5 "Нажмите Enter"
  exit 1
}

pause() {
  vertical_menu "current" 2 0 5 "Нажмите Enter"
}

is_backup_file() {
  local name="$1"

  case "$name" in
    *.sql.gz|*.tar.gz|*.sql|*.gz|*.zip)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

note_basename() {
  local name="$1"

  case "$name" in
    *.sql.gz) name="${name%.sql.gz}" ;;
    *.tar.gz) name="${name%.tar.gz}" ;;
    *.sql) name="${name%.sql}" ;;
    *.gz) name="${name%.gz}" ;;
    *.zip) name="${name%.zip}" ;;
  esac

  printf '%s' "$name"
}

note_exists() {
  [[ -f "$note_file" ]]
}

ensure_notes_dir() {
  if ! mkdir -p -- "$notes_dir"; then
    fail "Не удалось создать папку ${YELLOW}${notes_dir}${WHITE}."
  fi
}

open_note_editor() {
  ensure_notes_dir

  if ! command -v mcedit >/dev/null 2>&1; then
    fail "Редактор ${YELLOW}mcedit${WHITE} не найден."
  fi

  mcedit "$note_file"
  clear
}

view_note() {
  if ! command -v mcview >/dev/null 2>&1; then
    fail "Просмотрщик ${YELLOW}mcview${WHITE} не найден."
  fi

  if ! note_exists; then
    echo -e "Для бэкапа ${YELLOW}${file_name}${WHITE} заметки нет."
    pause
    return
  fi

  mcview "$note_file"
  clear
}

create_note() {
  open_note_editor
  if note_exists; then
    echo -e "Заметка ${GREEN}${note_key}${WHITE} создана."
  else
    echo -e "Заметка ${YELLOW}не сохранена${WHITE}."
  fi
  pause
}

edit_note() {
  open_note_editor
  echo -e "Редактирование заметки ${GREEN}${note_key}${WHITE} завершено."
  pause
}

delete_note() {
  echo -e "Удалить заметку для ${YELLOW}${note_key}${WHITE}?"
  vertical_menu "current" 2 0 5 "Нет" "Да"
  case $? in
    1)
      if rm -f -- "$note_file"; then
        echo -e "Заметка ${GREEN}удалена${WHITE}."
      else
        echo -e "${RED}Не удалось удалить${WHITE} заметку."
      fi
      ;;
    *)
      echo -e "Удаление ${YELLOW}отменено${WHITE}."
      ;;
  esac
  pause
}

clear

if [[ -z "$file_name" || -z "$directory" ]]; then
  fail "Не переданы параметры Midnight Commander."
fi

if [[ "$file_name" == "." || "$file_name" == ".." || "$file_name" == *"/"* ]]; then
  fail "Некорректное имя файла."
fi

if [[ ! -d "$directory" ]]; then
  fail "Каталог ${YELLOW}${directory}${WHITE} не найден."
fi

if [[ ! -f "${directory}/${file_name}" ]]; then
  fail "Файл ${YELLOW}${file_name}${WHITE} не найден."
fi

if ! is_backup_file "$file_name"; then
  fail "Заметки можно создавать только для архивов (${YELLOW}.sql.gz${WHITE}, ${YELLOW}.tar.gz${WHITE}, ${YELLOW}.zip${WHITE})."
fi

note_key="$(note_basename "$file_name")"
if [[ -z "$note_key" ]]; then
  fail "Не удалось определить имя заметки."
fi

notes_dir="${directory}/notes"
note_file="${notes_dir}/${note_key}.txt"

echo -e "Заметка для ${GREEN}${file_name}${WHITE}"
if note_exists; then
  echo -e "Файл: ${YELLOW}${note_file}${WHITE}"
else
  echo -e "Заметки пока нет."
fi
echo

menu_actions=()
menu_items=()
if note_exists; then
  menu_actions+=("view")
  menu_items+=("Смотреть заметку")
  menu_actions+=("edit")
  menu_items+=("Редактировать заметку")
  menu_actions+=("delete")
  menu_items+=("Удалить заметку")
else
  menu_actions+=("create")
  menu_items+=("Создать заметку")
fi
menu_actions+=("exit")
menu_items+=("Выйти")

vertical_menu "current" 2 0 20 "${menu_items[@]}"
choice=$?

if [[ $choice -eq 255 || $choice -ge ${#menu_actions[@]} ]]; then
  exit 0
fi

case "${menu_actions[$choice]}" in
  view) view_note ;;
  create) create_note ;;
  edit) edit_note ;;
  delete) delete_note ;;
  *) exit 0 ;;
esac