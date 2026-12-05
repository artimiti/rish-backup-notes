#!/usr/bin/env bash
# Install backup_note mod for RISH
# Assumes: running as root, /root/rish/ exists, /etc/mc/mc.menu exists
set -euo pipefail
umask 077

# 1. Копировать скрипт заметок
cp -- "$(dirname -- "${BASH_SOURCE[0]}")/backup_note.sh" /root/rish/scripts/backup_note.sh
chmod +x /root/rish/scripts/backup_note.sh

# 2. Добавить блок в /etc/mc/mc.menu после блока archive.sh
MENU_FILE="/etc/mc/mc.menu"
BACKUP_FILE="/etc/mc/mc.menu.bak"

# Сделаем простой бэкап (если ещё нет)
if [[ ! -f "$BACKUP_FILE" ]]; then
    cp -- "$MENU_FILE" "$BACKUP_FILE"
fi

# Вставить блок "Заметка" сразу после блока с archive.sh
# Ищем строку с "archive.sh" и вставляем после неё новый блок
if grep -q 'archive.sh' "$MENU_FILE"; then
    # Вставляем после последней строки с archive.sh
    LAST_ARCHIVE=$(grep -n 'archive.sh' "$MENU_FILE" | tail -1 | cut -d: -f1)
    # Блок вставки (с новыми строками в конце)
    INSERT_BLOCK=$'+ f \.gz$ | f \.sql$ | f \.zip$\nn  Заметкаn  bash /root/rish/scripts/backup_note.sh "%f" "%d"'
    # Используем sed: вставить после номера строки
    sed -i "$((LAST_ARCHIVE + 1))i\\${INSERT_BLOCK}" "$MENU_FILE"
else
    # В конец файла, если archive.sh нет
    echo '' >> "$MENU_FILE"
    echo '+ f \.gz$ | f \.sql$ | f \.zip$' >> "$MENU_FILE"
    echo 'n  Заметка' >> "$MENU_FILE"
    echo '  bash /root/rish/scripts/backup_note.sh "%f" "%d"' >> "$MENU_FILE"
fi

printf 'Installed.\nRun: from Midnight Commander on any backup file (.sql.gz, .tar.gz, .zip)\nNotes stored in notes/ next to the archive.\nUninstall: bash /root/rish/scripts/uninstall.sh (or remove block from mc.menu manually)\n'