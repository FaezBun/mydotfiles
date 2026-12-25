;;; my-dired.el --- dired + wdired: `ls -la` yang boleh edit -*- lexical-binding: t; -*-

;;; Commentary:
;; dired = ls -la dalam Emacs. RET buka file terus.
;; wdired (C-x C-q) = bahagian "gila" tu: seluruh listing jadi text yang
;; boleh edit — rename file, tukar permission, terus taip macam editor.
;; C-c C-c commit, C-c C-k batal.

;;; Code:

(use-package dired
  :ensure nil                              ;; built-in
  :commands (dired dired-jump)
  :config
  (setq dired-listing-switches "-alh --group-directories-first"  ;; ls -la look
        dired-dwim-target t
        dired-recursive-copies 'always
        dired-recursive-deletes 'top
        dired-deletion-confirmer (lambda (_) t)  ;; TERUS padam — takyah tanya apa-apa
        dired-clean-confirm-killing-deleted-buffers nil  ;; jangan tanya pasal buffer pulak
        dired-kill-when-opening-new-dired-buffer t))

(use-package wdired
  :ensure nil
  :config
  (setq wdired-allow-to-change-permissions 'advanced   ;; edit permissions too
        wdired-confirm-overwrite t))

;; Dotfiles toggle (H) via built-in dired-x omit
(use-package dired-x
  :ensure nil
  :after dired
  :config
  (setq dired-omit-files "\\`\\.[^.]"))

;; Expand directories inline with TAB
(use-package dired-subtree
  :after dired)

;; ---------------------------------------------------------------------------
;; dired keys (normal state)
;; ---------------------------------------------------------------------------
(with-eval-after-load 'dired
  (evil-define-key 'normal dired-mode-map
    (kbd "RET") #'dired-find-file
    "l" #'dired-find-file                ;; vim-style: l = open
    "h" #'dired-up-directory             ;; vim-style: h = up
    (kbd "C-x C-q") #'wdired-change-to-wdired-mode   ;; edit listing directly
    "R" #'dired-do-rename
    "C" #'dired-do-copy
    "D" #'dired-do-delete
    "+" #'dired-create-directory
    "Q" #'dired-do-query-replace-regexp  ;; batch replace across marked files
    "!" #'dired-do-shell-command
    "&" #'dired-do-async-shell-command
    "Z" #'dired-do-compress
    "m" #'dired-mark
    "u" #'dired-unmark
    "U" #'dired-unmark-all-marks
    "t" #'dired-toggle-marks
    "o" #'dired-find-file-other-window
    "H" #'dired-omit-mode
    (kbd "TAB") #'dired-subtree-toggle
    (kbd "<backtab>") #'dired-subtree-cycle))

(provide 'my-dired)
;;; my-dired.el ends here
