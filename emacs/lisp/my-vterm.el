;;; my-vterm.el --- Terminal + jump-to-error -*- lexical-binding: t; -*-

;;; Commentary:
;; vterm = the fast terminal (full VT100 emulation).
;; Plus the "press on an error line → jump to the code" trick:
;; `my/jump-to-file-at-point' parses path:line:col (gcc/clang/python style)
;; and opens that exact line.

;;; Code:

(use-package vterm
  :commands (vterm)
  :init
  (setq vterm-always-compile-module t)   ;; auto-build module, no prompt
  :config
  (setq vterm-max-scrollback 10000
        vterm-kill-buffer-on-exit t
        vterm-buffer-name-string "vterm:%s"))

(use-package multi-vterm
  :commands (multi-vterm multi-vterm-next multi-vterm-prev))

;; ---------------------------------------------------------------------------
;; Terminal helpers
;; ---------------------------------------------------------------------------
(defun my/vterm-here ()
  "Open vterm starting in the current buffer's directory."
  (interactive)
  (let ((default-directory (or (when buffer-file-name
                                 (file-name-directory buffer-file-name))
                               default-directory)))
    (vterm)))

(defun my/vterm-toggle ()
  "Show the vterm buffer, or bury it if it is already current."
  (interactive)
  (if (derived-mode-p 'vterm-mode)
      (quit-window)
    (let ((buf (cl-find-if (lambda (b)
                             (with-current-buffer b
                               (derived-mode-p 'vterm-mode)))
                           (buffer-list))))
      (if buf (pop-to-buffer buf) (my/vterm-here)))))

;; ---------------------------------------------------------------------------
;; Feature: press on an error line → open the exact code line
;; Handles:  main.c:42:8: error: ...   /   file.py", line 42
;; ---------------------------------------------------------------------------
(defun my/jump-to-file-at-point ()
  "Jump to the file:line[:col] reference near point.
Falls back to opening the filename at point."
  (interactive)
  (require 'cl-lib)
  (let* ((bol (line-beginning-position))
         (line (buffer-substring-no-properties bol (line-end-position)))
         (pos (- (point) bol))
         (found nil))
    ;; gcc/clang style: path:LINE[:COL]  (":" excluded dari file group supaya
    ;; path tak termakan LINE:COL sekali)
    (let ((start 0))
      (while (and (not found)
                  (string-match "\\([^ \t():\"'<>]+\\):\\([0-9]+\\)\\(?::\\([0-9]+\\)\\)?"
                                line start))
        (let ((m-beg (match-beginning 0))
              (m-end (match-end 0))
              (file (match-string 1 line))
              (lnum (string-to-number (match-string 2 line)))
              (col (and (match-string 3 line)
                        (string-to-number (match-string 3 line)))))
          (if (and (<= m-beg pos) (>= m-end pos))
              (setq found (list file lnum col))
            (setq start (max m-end (1+ start)))))))
    ;; Python style: File "path", line N
    (unless found
      (when (string-match "File \"\\([^\"]+\\)\", line \\([0-9]+\\)" line)
        (setq found (list (match-string 1 line)
                          (string-to-number (match-string 2 line))
                          nil))))
    ;; Fallback: plain filename at point
    (unless found
      (let ((f (thing-at-point 'filename t)))
        (when f (setq found (list f 1 nil)))))
    (unless found
      (user-error "Tiada rujukan file:line berhampiran point"))
    (pcase-let ((`(,file ,lnum ,col) found))
      (let ((path (if (file-name-absolute-p file)
                      file
                    (expand-file-name file default-directory))))
        (unless (file-exists-p path)
          (user-error "File tidak wujud: %s" path))
        (find-file path)
        (goto-char (point-min))
        (forward-line (1- lnum))
        (when col (move-to-column (1- col)))
        (recenter)))))

(provide 'my-vterm)
;;; my-vterm.el ends here
