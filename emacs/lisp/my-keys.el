;;; my-keys.el --- Leader key + navigation maps -*- lexical-binding: t; -*-

;;; Commentary:
;; ⭐ SEMUA shortcut ada kat sini — nak adjust, edit file ni je.
;; SPC = leader key (macam SpaceVim/Doom). Tekan SPC → which-key popup tunjuk
;; semua shortcut yang ada.
;;
;; RINGKASAN (penuh: ~/cod/mydotfiles/emacs/CHEATSHEET.md):
;;   SPC SPC  buffers       SPC f f  find file     SPC d d  dired (ls -la)
;;   SPC '    terminal      SPC w v  split         SPC c c  compile
;;   SPC /    ripgrep       SPC x    M-x           SPC q    quit
;;   SPC n d  daily note    SPC t t  tab baru      gf       jump file:line
;;   gt/gT    tukar tab     ]e/[e    next/prev error
;;
;; CONTOH EDIT:
;;   (a) Tambah shortcut baru — tambah baris dalam map, contoh dalam
;;       my/leader-open-map:   "f" #'find-file      → jadikan SPC o f
;;   (b) Tukar key — tukar "f" kepada huruf lain
;;   (c) Tukar function — tukar #'find-file kepada command lain
;;       (tak pasti nama? M-x describe-function)
;;   Lepas edit: M-x eval-buffer (terus apply) atau restart emacs.

;;; Code:

;; ---------------------------------------------------------------------------
;; which-key (built-in Emacs 30): popup guide bila tekan SPC
;; ---------------------------------------------------------------------------
(use-package which-key
  :ensure nil
  :config
  (setq which-key-idle-delay 0.4)
  (which-key-mode 1))

;; ---------------------------------------------------------------------------
;; Tabs (macam kitty tabs): gt/gT navigate, g1..g5 select
;; ---------------------------------------------------------------------------
(tab-bar-mode 1)
(setq tab-bar-show 1)   ;; show tab bar only when >1 tab (macam kitty)

(evil-define-key 'normal 'global (kbd "g t") #'tab-next)
(evil-define-key 'normal 'global (kbd "g T") #'tab-previous)
(dotimes (i 5)
  (let ((n (1+ i)))
    (evil-define-key 'normal 'global (kbd (format "g %d" n))
      (lambda () (interactive) (tab-bar-select-tab n)))))

;; ---------------------------------------------------------------------------
;; Error navigation (feature "tekan error → pergi line code")
;; ---------------------------------------------------------------------------
(evil-define-key 'normal 'global (kbd "]e") #'next-error)          ;; next error
(evil-define-key 'normal 'global (kbd "[e") #'previous-error)      ;; prev error
(evil-define-key 'normal 'global (kbd "]d") #'flymake-goto-next-error)
(evil-define-key 'normal 'global (kbd "[d") #'flymake-goto-prev-error)
(evil-define-key 'normal 'global (kbd "]b") #'next-buffer)
(evil-define-key 'normal 'global (kbd "[b") #'previous-buffer)

;; gf = jump to file:line:col under cursor (errors dalam vterm/output)
(evil-define-key 'normal 'global (kbd "gf") #'my/jump-to-file-at-point)

;; ---------------------------------------------------------------------------
;; Leader maps — ⭐ EDIT SINI untuk adjust shortcut
;; ---------------------------------------------------------------------------
(defvar-keymap my/leader-file-map
  :doc "Files"
  "f" #'find-file
  "r" #'consult-recent-file
  "s" #'save-buffer
  "R" #'rename-visited-file)

(defvar-keymap my/leader-buffer-map
  :doc "Buffers"
  "b" #'consult-buffer
  "k" #'kill-buffer
  "n" #'next-buffer
  "p" #'previous-buffer
  "s" #'save-buffer)

(defvar-keymap my/leader-window-map
  :doc "Windows"
  "v" #'split-window-right
  "s" #'split-window-below
  "c" #'delete-window
  "o" #'delete-other-windows
  "h" #'windmove-left
  "j" #'windmove-down
  "k" #'windmove-up
  "l" #'windmove-right
  "w" #'other-window
  "=" #'balance-windows)

(defvar-keymap my/leader-code-map
  :doc "Code / LSP"
  "c" #'compile
  "r" #'recompile
  "f" #'eglot-format-buffer
  "a" #'eglot-code-actions
  "R" #'eglot-rename
  "e" #'flymake-show-buffer-diagnostics)

(defvar-keymap my/leader-dired-map
  :doc "Dired"
  "d" #'dired
  "j" #'dired-jump)

(defvar-keymap my/leader-open-map
  :doc "Open"
  "t" #'my/vterm-here)

(defvar-keymap my/leader-notes-map
  :doc "Notes (Obsidian kit)"
  "d" #'my/notes-daily-note
  "t" #'my/notes-insert-template
  "s" #'my/notes-search
  "b" #'my/notes-backlinks
  "n" #'my/notes-new-note)

(defvar-keymap my/leader-tools-map
  :doc "Tools / toggles"
  "n" #'multi-vterm                      ;; terminal baru
  "t" #'tab-bar-new-tab                  ;; tab baru (macam kitty ctrl+shift+t)
  "c" #'tab-bar-close-tab                ;; tutup tab
  "o" #'tab-bar-close-other-tabs         ;; tutup semua tab lain
  "m" #'markdown-toggle-markup-hiding    ;; live-preview render mode
  "w" #'whitespace-mode
  "l" #'display-line-numbers-mode)

(defvar-keymap my/leader-map
  :doc "Leader key"
  "SPC" #'consult-buffer
  "'"   #'my/vterm-toggle
  "/"   #'consult-ripgrep
  "x"   #'execute-extended-command
  "q"   #'save-buffers-kill-emacs
  "f"   my/leader-file-map
  "b"   my/leader-buffer-map
  "w"   my/leader-window-map
  "c"   my/leader-code-map
  "d"   my/leader-dired-map
  "o"   my/leader-open-map
  "n"   my/leader-notes-map
  "t"   my/leader-tools-map)

(define-key evil-normal-state-map (kbd "SPC") my/leader-map)

;; Leader kena override dalam buffer special — kalau tak, key SPC dicuri
;; oleh mode tu (contoh dired: SPC = dired-mark, sebab tu "SPC f f tak jadi"
;; lepas masuk dired). Motion state = help/info dll.
(evil-define-key 'motion 'global (kbd "SPC") my/leader-map)
(with-eval-after-load 'dired
  (evil-define-key 'normal dired-mode-map (kbd "SPC") my/leader-map))
(with-eval-after-load 'compile
  (evil-define-key 'normal compilation-mode-map (kbd "SPC") my/leader-map))

(provide 'my-keys)
;;; my-keys.el ends here
