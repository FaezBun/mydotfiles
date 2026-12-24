;;; my-langs.el --- LSP: C, C++, web (HTML/CSS/JS) -*- lexical-binding: t; -*-

;;; Commentary:
;; Scope (ikut permintaan — no bloat): C, C++, HTML, CSS, JS.
;; Markdown dapat markdown-mode (dalam my-notes.el), tak perlu LSP.
;; eglot = built-in Emacs 30, zero extra packages.
;; Servers: clangd (C/C++), typescript-language-server (JS),
;;          vscode-html/css-language-server (web).

;;; Code:

(use-package eglot
  :ensure nil                              ;; built-in
  :commands (eglot eglot-ensure eglot-format-buffer
              eglot-code-actions eglot-rename)
  :config
  (setq eglot-autoshutdown t
        eglot-sync-connect 1
        eglot-events-buffer-config '(:size 0))   ;; quiet logs
  ;; Explicit server selection (built-in defaults cover clangd & ts-ls,
  ;; the web servers come from npm: vscode-langservers-extracted)
  (add-to-list 'eglot-server-programs
               '((c-mode c++-mode c-ts-mode c++-ts-mode) . ("clangd")))
  (add-to-list 'eglot-server-programs
               '((js-mode js-ts-mode) . ("typescript-language-server" "--stdio")))
  (add-to-list 'eglot-server-programs
               '((html-mode mhtml-mode) . ("vscode-html-language-server" "--stdio")))
  (add-to-list 'eglot-server-programs
               '((css-mode css-ts-mode) . ("vscode-css-language-server" "--stdio"))))

;; Auto-start LSP in the supported languages only
(dolist (hook '(c-mode-hook c++-mode-hook
                js-mode-hook
                html-mode-hook css-mode-hook))
  (add-hook hook #'eglot-ensure))

;; Format on demand only (SPC c f) — NOT on save, so nothing restyles
;; your code behind your back. Flip this on later if you want it:
(defvar my/format-on-save nil
  "When non-nil, run eglot-format-buffer on save in LSP buffers.")
(defun my/eglot-format-on-save-maybe ()
  (when (and my/format-on-save (eglot-managed-p))
    (eglot-format-buffer)))
(add-hook 'after-save-hook #'my/eglot-format-on-save-maybe)

(provide 'my-langs)
;;; my-langs.el ends here
