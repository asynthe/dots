@echo off
rem Editor for `pass edit` (gopass): gopass on Windows runs $EDITOR as one executable and
rem won't split flags out of it, so the flags live here. No swap (-n), no shada (-i NONE), and
rem no undo/backup files (-c runs after the config, so the config can't turn them back on).
nvim -n -i NONE -c "setlocal noswapfile noundofile nobackup nowritebackup" %*
