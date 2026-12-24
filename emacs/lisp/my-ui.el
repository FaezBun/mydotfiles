;;; my-ui.el --- Theme & colours (terminal-only) -*- lexical-binding: t; -*-

;;; Commentary:
;; Terminal-only setup (GUI dah dibuang untuk elak bloat).
;; Palette ikut kitty.conf: Doom One (#282c34/#51afef). Font & size = kitty
;; yang tentukan (font_family JetBrains Mono, font_size 12).

;;; Code:

;; ---------------------------------------------------------------------------
;; Theme: Doom One — same palette as the kitty theme
;; ---------------------------------------------------------------------------
(use-package doom-themes
  :config
  (load-theme 'doom-one t))

;; ---------------------------------------------------------------------------
;; TUI: biar wallpaper kitty nampak kat belakang teks.
;; Sama teknik dengan `guibg=NONE` dalam init.vim nvim kau — editor jangan
;; melukis background opaque, biar terminal (kitty) yang render wallpaper dia.
;; ---------------------------------------------------------------------------
(unless (display-graphic-p)
  (dolist (face '(default fixed-pitch fixed-pitch-serif variable-pitch))
    (set-face-attribute face nil :background "unspecified-bg")))

;; ---------------------------------------------------------------------------
;; Colours pulled from kitty.conf
;; ---------------------------------------------------------------------------
(set-face-attribute 'cursor nil :background "#51afef")       ;; cursor
(set-face-attribute 'region nil :background "#3e4451")       ;; selection_background
(set-face-attribute 'fill-column-indicator nil                ;; colorcolumn=80
                    :foreground "#3e4451" :background 'unspecified)

;; listchars in darkgray (SpecialKey ctermfg=darkgray in init.vim)
(set-face-attribute 'whitespace-tab nil :foreground "#4b5263" :background 'unspecified)
(set-face-attribute 'whitespace-trailing nil :foreground "#4b5263" :background 'unspecified)

;; hlsearch look
(set-face-attribute 'lazy-highlight nil :background "#3e4451" :foreground "#bbc2cf")

;; Line numbers
(set-face-attribute 'line-number nil :foreground "#4b5263" :background 'unspecified)
(set-face-attribute 'line-number-current-line nil :foreground "#bbc2cf" :background 'unspecified)

;; ---------------------------------------------------------------------------
;; Mode line: clean macam vim — MODE, buffer, (major), line:col
;; Buang semua sampah: -UUU:@%*- (coding system), F10 (frame), minor-mode
;; lighters (WK, unimpaired dll). Warna ikut mode macam statusline vim.
;; ---------------------------------------------------------------------------
(setq-default mode-line-format
              (list
               " "
               '(:eval (propertize
                        (upcase (symbol-name (or evil-state 'emacs)))
                        'face (list :weight 'bold
                                    :foreground (pcase evil-state
                                                  ('normal  "#98be65")
                                                  ('insert  "#51afef")
                                                  ('visual  "#c678dd")
                                                  ('replace "#ecbe7b")
                                                  (_        "#bbc2cf")))))
               "  %b"
               "  ("
               '(:eval mode-name)
               ")"
               "  %l:%c"
               '(:eval (when (buffer-modified-p) "  [+]"))))

;; ---------------------------------------------------------------------------
;; Chrome minimal
;; ---------------------------------------------------------------------------
(blink-cursor-mode 0)                       ;; solid cursor like kitty
(setq mode-line-compact t
      frame-title-format '("%b — Emacs"))

(provide 'my-ui)
;;; my-ui.el ends here
