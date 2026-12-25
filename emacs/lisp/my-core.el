;;; my-core.el --- Editor defaults (ported from init.vim) -*- lexical-binding: t; -*-

;;; Commentary:
;; Every setting here mirrors the nvim config in ~/cod/mydotfiles/init.vim:
;; relative numbers, smartcase search, 4-space indent, listchars, colorcolumn,
;; wrap+linebreak, backups off the repo.

;;; Code:

;; ---------------------------------------------------------------------------
;; Indentation — tabstop=4 shiftwidth=4 expandtab
;; ---------------------------------------------------------------------------
(setq-default tab-width 4
              indent-tabs-mode nil
              standard-indent 4
              fill-column 80)                    ;; colorcolumn=80

;; ---------------------------------------------------------------------------
;; Files & backups (redirected to ~/.local/state in init.el)
;; ---------------------------------------------------------------------------
(setq backup-by-copying t
      delete-old-versions t
      kept-new-versions 6
      kept-old-versions 2
      version-control t
      auto-save-default nil                 ;; autosave DIMATIKAN (tiada file #...#,
                                            ;; tiada prompt "recover auto-saved file")
      create-lockfiles nil
      require-final-newline t
      delete-by-moving-to-trash t           ;; delete TERUS ke recycle bin (auto, tanpa confirm)
      vc-follow-symlinks t)                      ;; dotfiles are symlinks!
(defalias 'yes-or-no-p 'y-or-n-p)
(setq use-short-answers t
      confirm-kill-emacs nil              ;; exit terus, tak payah y/n
      ring-bell-function 'ignore
      sentence-end-double-space nil)

;; ---------------------------------------------------------------------------
;; Search — incsearch + hlsearch + smartcase
;; search-upper-case: uppercase in pattern => case-sensitive (vim smartcase)
;; ---------------------------------------------------------------------------
(setq search-upper-case t
      isearch-lazy-count t
      lazy-highlight-initial-delay 0
      case-fold-search t)

;; ---------------------------------------------------------------------------
;; Wrapping — `set wrap linebreak` (wrap at word boundaries)
;; ---------------------------------------------------------------------------
(setq-default truncate-lines nil
              word-wrap t)

;; ---------------------------------------------------------------------------
;; listchars=tab:|\ ,trail:-  →  whitespace-mode
;; (tab shows as |, trailing whitespace highlighted; faces dimmed in my-ui)
;; ---------------------------------------------------------------------------
(setq whitespace-style '(face tabs trailing tab-mark)
      whitespace-display-mappings '((tab-mark ?\t [?|])))
(global-whitespace-mode 1)

;; ---------------------------------------------------------------------------
;; number relativenumber
;; ---------------------------------------------------------------------------
(setq display-line-numbers-type 'relative
      display-line-numbers-width 3)
(global-display-line-numbers-mode 1)

;; ---------------------------------------------------------------------------
;; colorcolumn=80 → fill column indicator (all editing buffers)
;; ---------------------------------------------------------------------------
(setq-default display-fill-column-indicator-column 80)
(dolist (hook '(prog-mode-hook text-mode-hook conf-mode-hook))
  (add-hook hook #'display-fill-column-indicator-mode))

;; ---------------------------------------------------------------------------
;; Behaviour
;; ---------------------------------------------------------------------------
(electric-indent-mode 1)     ;; autoindent
(electric-pair-mode 1)       ;; autopairs (QoL; say if you don't want it)
(delete-selection-mode 1)    ;; typing over a selection replaces it (vim-like)
(setq select-enable-clipboard t
      select-enable-primary nil
      kill-do-not-save-duplicates t
      scroll-margin 4
      scroll-conservatively 101
      scroll-preserve-screen-position t)

;; ---------------------------------------------------------------------------
;; Quality of life (tiny, no packages)
;; ---------------------------------------------------------------------------
(recentf-mode 1)
(save-place-mode 1)
(savehist-mode 1)
(global-auto-revert-mode 1)          ;; refresh buffers (incl. dired) on change
(setq global-auto-revert-non-file-buffers t
      recentf-max-saved-items 200)

(provide 'my-core)
;;; my-core.el ends here
