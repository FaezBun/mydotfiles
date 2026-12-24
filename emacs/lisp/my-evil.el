;;; my-evil.el --- Evil + nvim quirks -*- lexical-binding: t; -*-

;;; Commentary:
;; Evil-mode with the exact quirks from init.vim:
;;   nnoremap a i / nnoremap i a  (swap insert/append)
;;   S-Tab = >> / >gv, Backspace = << / <gv

;;; Code:

(use-package evil
  :init
  (setq evil-want-integration t
        evil-want-keybinding nil          ;; evil-collection handles modes
        evil-undo-system 'undo-redo       ;; built-in undo, no undo-tree
        evil-want-C-u-scroll t            ;; C-u scrolls like nvim
        evil-want-Y-yank-to-eol t         ;; Y = y$ like nvim
        evil-split-window-below t
        evil-vsplit-window-right t
        evil-echo-state nil
        evil-symbol-word-search t)
  :config
  (evil-mode 1))

(use-package evil-collection
  :after evil
  :config
  ;; Only the modes we use — no bloat
  (setq evil-collection-mode-list '(compile dired ibuffer vterm xref))
  (evil-collection-init))

(use-package evil-surround
  :config
  (global-evil-surround-mode 1))

(use-package evil-commentary
  :config
  (evil-commentary-mode 1))

;; ---------------------------------------------------------------------------
;; init.vim quirk: `nnoremap a i` / `nnoremap i a`
;; Normal state only — operator-pending/visual untouched, so `ciw`, `da"`
;; and friends keep working.
;; ---------------------------------------------------------------------------
(define-key evil-normal-state-map "a" #'evil-insert)
(define-key evil-normal-state-map "i" #'evil-append)

;; ---------------------------------------------------------------------------
;; init.vim quirk: S-Tab = >> (>gv in visual), Backspace = << (<gv in visual)
;; GUI sends S-Tab as <backtab>, so bind both.
;; ---------------------------------------------------------------------------
(define-key evil-normal-state-map (kbd "S-<tab>") (kbd ">>"))
(define-key evil-normal-state-map (kbd "<backtab>") (kbd ">>"))
(define-key evil-visual-state-map (kbd "S-<tab>") (kbd ">gv"))
(define-key evil-visual-state-map (kbd "<backtab>") (kbd ">gv"))
(define-key evil-normal-state-map (kbd "<backspace>") (kbd "<<"))
(define-key evil-visual-state-map (kbd "<backspace>") (kbd "<gv"))

;; wdired = plain text editing, so enter insert state automatically
(add-hook 'wdired-mode-hook #'evil-insert-state)

;; ---------------------------------------------------------------------------
;; ESC dalam minibuffer (find-file, slash command, semua prompt) = BATAL.
;; Habit vim. Evil tak aktif dalam minibuffer, jadi bind terus ke minibuffer
;; maps. Dalam terminal, ESC mentah = Meta prefix (tunggu key kedua) — sebab
;; tu ada translation ESC→escape-event untuk minibuffer je + fallback ESC ESC.
;; Yang hilang cuma "ESC sebagai Meta prefix" dalam prompt (M-p/M-n history
;; masih jalan via Alt). C-g tetap jalan sebagai backup.
;; ---------------------------------------------------------------------------
(defun my/minibuffer-escape-quit ()
  "ESC dalam minibuffer: terus batal."
  (interactive)
  (abort-recursive-edit))

(dolist (map (list minibuffer-local-map
                   minibuffer-local-ns-map
                   minibuffer-local-completion-map
                   minibuffer-local-must-match-map))
  (define-key map (kbd "<escape>") #'my/minibuffer-escape-quit)
  (define-key map (kbd "ESC ESC") #'my/minibuffer-escape-quit))

(defun my/minibuffer-escape-setup ()
  "Translate ESC mentah → escape event dalam minibuffer sahaja.
(Dalam terminal, ESC mentah = Meta prefix yang tunggu key kedua — translation
 ni buat ESC tunggal terus jadi batal. key-translation-map boleh buffer-local.)"
  (condition-case err
      (setq-local key-translation-map
                  (make-composed-keymap
                   (let ((m (make-sparse-keymap)))
                     (define-key m (kbd "ESC") (kbd "<escape>"))
                     m)
                   key-translation-map))
    (error (message "my/escape-setup-err=%S" err))))

(add-hook 'minibuffer-setup-hook #'my/minibuffer-escape-setup)

(provide 'my-evil)
;;; my-evil.el ends here
