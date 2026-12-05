# RISH Backup Notes

A small mod for [RISH](https://github.com/Delo-Design/rish) that lets you attach a text note to every backup archive (`.sql.gz`, `.tar.gz`, `.sql`, `.gz`, `.zip`) from Midnight Commander.

## What it does

- Adds a **Заметка** (Note) entry to the MC menu for backup files.
- The note is stored in a `notes/` folder next to the archive, named after the archive without its extension (e.g. `site_2026-08-14.sql.gz` → `notes/site_2026-08-14.txt`).
- Note and archive are linked **only by file name** (not inode, not content, not date).

## Requirements

- RISH 2.x with the standard layout (`/root/rish/windows.sh`, `/root/rish/scripts/`).
- Midnight Commander (`mc`, `mcedit`, `mcview`).
- Run the installer as **root**.

No additional packages are needed.

## Installation

### A. From archive without Git (recommended)

```bash
curl -fsSL https://github.com/<your-profile>/rish-backup-notes/archive/refs/tags/v1.0.0.tar.gz -o /tmp/rbn.tar.gz &&
mkdir -p /tmp/rbn &&
tar -xzf /tmp/rbn.tar.gz --strip-components=1 -C /tmp/rbn &&
bash /tmp/rbn/install.sh
```

### B. Via Git

```bash
git clone --depth 1 --branch v1.0.0 https://github.com/<your-profile>/rish-backup-notes.git
cd rish-backup-notes
bash install.sh
```

The installer:

- copies `backup_note.sh` to `/root/rish/scripts/backup_note.sh` and makes it executable;
- adds the **Заметка** block to `/etc/mc/mc.menu` right after the **Архивировать** block (with a `.bak` backup).

Restart Midnight Commander after installation.

## Usage

1. In Midnight Commander, place the cursor on a backup file (`.sql.gz`, `.tar.gz`, `.sql`, `.gz`, `.zip`).
2. Press `F2` (or the menu key) and choose **Заметка**.
3. Choose **Создать заметку** / **Смотреть заметку** / **Редактировать заметку** / **Удалить заметку**.

The note is stored at:

```
<directory of archive>/notes/<archive-name-without-extension>.txt
```

Notes are **not touched** by the mod itself and survive archive deletion.

## Uninstall

Run as root:

```bash
bash /root/rish/scripts/uninstall.sh
```

(or remove the block from `/etc/mc/mc.menu` and delete `/root/rish/scripts/backup_note.sh`).

The `notes/` folders and `.txt` files are **not removed**.

## License

MIT