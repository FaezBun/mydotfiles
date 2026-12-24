;;; early-init.el --- Pre-init configuration -*- lexical-binding: t; -*-

;;; Commentary:
;; Loaded before package.el and before the GUI frame is created.
;; Purpose: startup speed + remove bloat early.

;;; Code:

;; ---------------------------------------------------------------------------
;; Garbage collection: long leash while starting up, normal afterwards
;; ---------------------------------------------------------------------------
(setq gc-cons-threshold (* 256 1024 1024)
      gc-cons-percentage 0.6)
(add-hook 'emacs-startup-hook
          (lambda ()
            (setq gc-cons-threshold (* 32 1024 1024)
                  gc-cons-percentage 0.1)))

;; ---------------------------------------------------------------------------
;; Packages are managed explicitly in init.el
;; ---------------------------------------------------------------------------
(setq package-enable-at-startup nil)

;; ---------------------------------------------------------------------------
;; Remove bloat before the first frame exists
;; ---------------------------------------------------------------------------
(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)

(setq frame-inhibit-implied-resize t
      frame-resize-pixelwise t
      inhibit-startup-screen t
      inhibit-startup-echo-area-message user-login-name
      initial-scratch-message nil
      use-file-dialog nil
      use-dialog-box nil)

;; ---------------------------------------------------------------------------
;; I/O: bigger chunks help LSP throughput (eglot speaks JSON-RPC)
;; ---------------------------------------------------------------------------
(setq read-process-output-max (* 1024 1024))

;; ---------------------------------------------------------------------------
;; Native compilation: JIT + quiet warnings
;; ---------------------------------------------------------------------------
(setq native-comp-async-report-warnings-errors 'silent
      native-comp-jit-compilation t)

;; Keep the compiled .eln cache OUT of the config repo (it lives in a symlink)
(defvar my/cache-directory (expand-file-name "~/.cache/emacs/")
  "Caches (eln-cache and friends) — kept out of the config repo.")
(make-directory my/cache-directory t)
(let ((eln-dir (expand-file-name "eln-cache" my/cache-directory)))
  (make-directory eln-dir t)
  (if (fboundp 'startup-redirect-eln-cache)
      (startup-redirect-eln-cache eln-dir)
    (when (boundp 'native-comp-eln-load-path)
      (add-to-list 'native-comp-eln-load-path eln-dir))))

(setq load-prefer-newer t)

(provide 'early-init)
;;; early-init.el ends here
