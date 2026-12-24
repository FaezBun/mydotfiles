;;; init.el --- Minimal, keyboard-driven Emacs config -*- lexical-binding: t; -*-

;;; Commentary:
;; Single entry point. Every module lives in lisp/.
;; Runtime state (elpa, backups, caches) lives OUTSIDE the config repo so the
;; dotfiles repo stays clean.

;;; Code:

;; ---------------------------------------------------------------------------
;; Paths — config repo is read-only in spirit; state goes to XDG-ish dirs
;; ---------------------------------------------------------------------------
(defconst my/state-directory (expand-file-name "~/.local/state/emacs/")
  "Mutable state: backups, autosaves, recentf, custom-file.")
(defconst my/cache-directory (expand-file-name "~/.cache/emacs/")
  "Caches: eln-cache, transient.")
(defconst my/data-directory (expand-file-name "~/.local/share/emacs/")
  "Installed data: elpa packages.")

(dolist (dir (list my/state-directory my/cache-directory my/data-directory))
  (make-directory dir t))

(setq custom-file (expand-file-name "custom.el" my/state-directory))
(setq package-user-dir (expand-file-name "elpa" my/data-directory))
(setq backup-directory-alist `(("." . ,(expand-file-name "backup" my/state-directory))))
(setq auto-save-file-name-transforms `((".*" ,(expand-file-name "autosave/" my/state-directory) t)))
(setq auto-save-list-file-prefix (expand-file-name "auto-save-list/.saves-" my/state-directory))
(setq recentf-save-file (expand-file-name "recentf" my/state-directory))
(setq bookmark-default-file (expand-file-name "bookmarks" my/state-directory))
(setq project-list-file (expand-file-name "projects" my/state-directory))
(setq savehist-file (expand-file-name "savehist" my/state-directory))
(setq save-place-file (expand-file-name "places" my/state-directory))
(setq transient-history-file (expand-file-name "transient/history.el" my/cache-directory))
(setq transient-levels-file (expand-file-name "transient/levels.el" my/cache-directory))
(setq transient-values-file (expand-file-name "transient/values.el" my/cache-directory))
(setq url-configuration-directory (expand-file-name "url/" my/cache-directory))

;; ---------------------------------------------------------------------------
;; Modules (order matters: my-keys last)
;; ---------------------------------------------------------------------------
(add-to-list 'load-path
             (expand-file-name "lisp"
                              (file-name-directory
                               (or load-file-name buffer-file-name))))

;; ---------------------------------------------------------------------------
;; Packages from MELPA
;; ---------------------------------------------------------------------------
(require 'package)
(setq package-archives '(("gnu"    . "https://elpa.gnu.org/packages/")
                         ("nongnu" . "https://elpa.nongnu.org/nongnu/")
                         ("melpa"  . "https://melpa.org/packages/"))
      package-archive-priorities '(("gnu" . 3) ("nongnu" . 2) ("melpa" . 1)))
;; Quickstart: guna activation file siap-siap — JANGAN parse archive MELPA
;; (~7MB) setiap kali start. Auto-refresh bila install/buang package.
(setq package-quickstart t
      package-quickstart-file (expand-file-name "package-quickstart.el" my/data-directory))
(if (file-exists-p package-quickstart-file)
    (load package-quickstart-file 'nomessage 'nosuffix)
  (package-initialize)
  (package-quickstart-refresh))

(require 'use-package)
(setq use-package-always-ensure t)

;; GUI Emacs does not inherit the shell PATH (nvm, go, ~/.local/bin...)
;; so import it before anything needs an external tool (language servers).
(when (display-graphic-p)
  (use-package exec-path-from-shell
    :config
    (setq exec-path-from-shell-variables '("PATH" "GOPATH" "GOBIN" "NVM_DIR"))
    (exec-path-from-shell-initialize)))

(require 'my-core)
(require 'my-ui)
(require 'my-evil)
(require 'my-completion)
(require 'my-vterm)
(require 'my-dired)
(require 'my-langs)
(require 'my-notes)
(require 'my-keys)

;; Load machine-local overrides last (never committed)
(load custom-file 'noerror 'nomessage)

(provide 'init)
;;; init.el ends here
