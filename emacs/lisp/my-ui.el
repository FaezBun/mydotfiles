;;; my-ui.el --- Theme, font, transparency -*- lexical-binding: t; -*-

;;; Commentary:
;; Mirrors kitty.conf: Doom One palette (#282c34/#51afef), JetBrains Mono 12,
;; background_opacity 0.7, red-free minimal chrome.

;;; Code:

;; ---------------------------------------------------------------------------
;; Theme: Doom One — same palette as the kitty theme
;; ---------------------------------------------------------------------------
(use-package doom-themes
  :config
  (load-theme 'doom-one t))

;; ---------------------------------------------------------------------------
;; Font: JetBrains Mono 12 (same as kitty.conf)
;; ---------------------------------------------------------------------------
(set-face-attribute 'default nil :family "JetBrains Mono" :height 120)
;; ---------------------------------------------------------------------------
;; Background: opacity DIBUANG (buruk untuk mata). GUI Emacs tak boleh render
;; gambar sebagai background dalam frame (feature belum masuk upstream —
;; bug#16992). Cara dapatkan wallpaper macam kitty: taip `emacs` dalam kitty —
;; kitty render ~/pic/wallpaper.jpg kat belakang teks, sama macam nvim kau.
;; ---------------------------------------------------------------------------
(set-frame-parameter nil 'alpha-background 100)
(add-to-list 'default-frame-alist '(alpha-background . 100))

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

;; ---------------------------------------------------------------------------
;; Line numbers + invisible left padding (foldcolumn=4 trick in init.vim)
;; ---------------------------------------------------------------------------
(set-face-attribute 'line-number nil :foreground "#4b5263" :background 'unspecified)
(set-face-attribute 'line-number-current-line nil :foreground "#bbc2cf" :background 'unspecified)
(fringe-mode '(16 . 8))
(set-face-attribute 'fringe nil :background 'unspecified :foreground 'unspecified)

;; ---------------------------------------------------------------------------
;; Frame chrome
;; ---------------------------------------------------------------------------
(blink-cursor-mode 0)                       ;; solid cursor like kitty
(setq mode-line-compact t
      frame-title-format '("%b — Emacs"))

(provide 'my-ui)
;;; my-ui.el ends here
