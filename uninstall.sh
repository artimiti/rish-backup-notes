#!/usr/bin/env bash
# Uninstall backup_note mod for RISH
# Removes script and mc.menu block

set -euo pipefail
umask 077

# 1. Удаляем скрипт backup_note.sh
rm -f /root/rish/scripts/backup_note.sh

# 2. Удаляем блок "Заметка" из /etc/mc/mc.menu
MENU_FILE="/etc/mc/mc.menu"

# Если был сделан бэкап - восстановим
if [[ -f "/etc/mc/mc.menu.bak" ]]; then
    cp -- "/etc/mc/mc.menu.bak" "$MENU_FILE"
fi

# Удаляем строки с "Заметка" и строки с "bash /root/rish/scripts/backup_note.sh"
# Ищем по нескольким вариантам, чтобы корректно удалить блок
sed -i '/Заметка/d' "$MENU_FILE"
sed -i '/bash \/root\/rish\/scripts\/backup_note.sh/d' "$MENU_FILE"

printf 'Uninstalled.\nTo completely remove the block, edit /etc/mc/mc.menu manually and remove the lines:\n+ f \.gz$ | f \.sql$ | f \.zip$\nn  Заметкаn  bash /root/rish/scripts/backup_note.sh "%f" "%d"\n'