(cond
 ((eq system-type 'gnu/linux)
  (progn

    ;; Linux configuration
    (setq user-emacs-directory (expand-file-name "~/.config/emacs/"))               ; Set the user configuration directory
    (load (expand-file-name "config.el" user-emacs-directory))))                    ; Load the main configuration
 ((eq system-type 'windows-nt)
  (progn

    (load (expand-file-name "config.el" user-emacs-directory))))
)
