;;; my-completion.el --- vertico/orderless/corfu/consult -*- lexical-binding: t; -*-

;;; Commentary:
;; coc.nvim replacement: in-buffer popup (corfu) with TAB cycling + RET
;; confirm exactly like the TAB/CR mappings in init.vim, plus fuzzy finding
;; (vertico + orderless) and consult for buffers/search.

;;; Code:

;; ---------------------------------------------------------------------------
;; corfu: in-buffer completion popup (the coc.nvim pum)
;; ---------------------------------------------------------------------------
(use-package corfu
  :init
  (global-corfu-mode 1)
  :config
  (setq corfu-auto t
        corfu-auto-delay 0.15
        corfu-auto-prefix 2
        corfu-cycle t
        corfu-preselect 'first
        corfu-on-exact-match nil)         ;; never auto-accept; RET always decides
  ;; Vertico handles minibuffer completion — jangan biar corfu-auto kacau
  ;; prompt evil-ex (:w, :q dll) atau minibuffer lain
  (add-hook 'minibuffer-setup-hook (lambda () (setq-local corfu-auto nil)))
  ;; TAB / S-Tab / RET behave like the coc.nvim config in init.vim
  (define-key corfu-map (kbd "TAB") #'corfu-next)
  (define-key corfu-map (kbd "<tab>") #'corfu-next)
  (define-key corfu-map (kbd "S-TAB") #'corfu-previous)
  (define-key corfu-map (kbd "<backtab>") #'corfu-previous)
  (define-key corfu-map (kbd "RET") #'corfu-complete))

;; Cape: extra completion sources (dabbrev = word completion from buffer)
(use-package cape
  :config
  (add-hook 'completion-at-point-functions #'cape-dabbrev 90 t))

;; ---------------------------------------------------------------------------
;; vertico + orderless + marginalia: fuzzy lists for find-file, M-x, etc.
;; ---------------------------------------------------------------------------
(use-package vertico
  :init
  (vertico-mode 1)
  :config
  (setq vertico-count 12
        vertico-cycle t))

(use-package orderless
  :config
  (setq completion-styles '(orderless basic)
        completion-category-defaults nil
        completion-category-overrides '((file (styles partial-completion)))))

(use-package marginalia
  :init
  (marginalia-mode 1))

;; ---------------------------------------------------------------------------
;; consult: buffers, recent files, ripgrep
;; ---------------------------------------------------------------------------
(use-package consult)

(provide 'my-completion)
;;; my-completion.el ends here
