;;; my-notes.el --- Obsidian-style notes -*- lexical-binding: t; -*-

;;; Commentary:
;; Slash commands macam plugin Obsidian: taip `/` dalam .md → popup →
;; RET terus apply (/h1 terus jadi heading #, /date terus taip tarikh, dll).
;; Plus [[wikilink]] completion, daily notes, templates, search/backlinks.

;;; Code:

(require 'cl-lib)
(require 'subr-x)

(use-package markdown-mode
  :mode ("\\.md\\'" "\\.markdown\\'")
  :config
  (setq markdown-fontify-code-blocks-natively t))

;; ---------------------------------------------------------------------------
;; Settings — adjust these to match your vaults
;; ---------------------------------------------------------------------------
(defvar my/notes-directories '("~/cod/Vexo" "~/cod/serv/blog/content")
  "Vault directories searched for notes/wikilinks/backlinks.")

(defvar my/notes-daily-directory "~/cod/Vexo/daily"
  "Where daily notes live.")

(defvar my/notes-templates-directory "~/cod/Vexo/templates"
  "Templates folder for `my/notes-insert-template'.")

(defvar my/slash-date-format "%Y-%m-%d"
  "Date format for /date and /datetime.")

(defvar my/slash-time-format "%H:%M"
  "Time format for /time and /datetime.")

;; ---------------------------------------------------------------------------
;; Slash command implementations
;; Each one just inserts; the slash machinery deletes `/cmd` first.
;; ---------------------------------------------------------------------------
(defun my/slash-date () (insert (format-time-string my/slash-date-format)))
(defun my/slash-time () (insert (format-time-string my/slash-time-format)))
(defun my/slash-datetime ()
  (insert (format-time-string
           (concat my/slash-date-format " " my/slash-time-format))))
(defun my/slash-h1 () (insert "# "))
(defun my/slash-h2 () (insert "## "))
(defun my/slash-h3 () (insert "### "))
(defun my/slash-heading ()
  "Heading at the current section's level."
  (insert (make-string (my/notes--current-heading-level) ?#) " "))
(defun my/slash-todo () (insert "- [ ] "))
(defun my/slash-quote () (insert "> "))
(defun my/slash-code () (insert "```\n\n```") (forward-line -1))
(defun my/slash-hr () (insert "---\n"))
(defun my/slash-table ()
  (insert "| Column 1 | Column 2 |\n|----------|----------|\n|          |          |")
  (forward-line -2)
  (forward-char 2))
(defun my/slash-link () (call-interactively #'my/notes-insert-wikilink))
(defun my/slash-here ()
  "Link to the current section: [[note#heading]]."
  (insert (format "[[%s#%s]]"
                  (file-name-base (or buffer-file-name (buffer-name)))
                  (my/notes--current-heading-text))))
(defun my/slash-frontmatter ()
  (insert "---\ntitle: \ndate: " (format-time-string my/slash-date-format)
          "\ntags: []\n---\n")
  (forward-line -4)
  (end-of-line))

;; ---------------------------------------------------------------------------
;; The command table — nak tambah command sendiri? Tambah satu baris sini.
;; ---------------------------------------------------------------------------
(defvar my/slash-commands
  '(("date"        . my/slash-date)
    ("time"        . my/slash-time)
    ("datetime"    . my/slash-datetime)
    ("h1"          . my/slash-h1)
    ("h2"          . my/slash-h2)
    ("h3"          . my/slash-h3)
    ("heading"     . my/slash-heading)
    ("todo"        . my/slash-todo)
    ("checkbox"    . my/slash-todo)
    ("quote"       . my/slash-quote)
    ("code"        . my/slash-code)
    ("table"       . my/slash-table)
    ("hr"          . my/slash-hr)
    ("link"        . my/slash-link)
    ("here"        . my/slash-here)
    ("frontmatter" . my/slash-frontmatter))
  "Slash commands: NAME . INSERT-FUNCTION. Tambah sendiri dengan senang.")

;; ---------------------------------------------------------------------------
;; Helpers
;; ---------------------------------------------------------------------------
(defun my/notes--current-heading-level ()
  (save-excursion
    (if (re-search-backward "^\\(#+\\) " nil t)
        (length (match-string 1))
      2)))

(defun my/notes--current-heading-text ()
  (save-excursion
    (if (re-search-backward "^#+ \\(.*\\)$" nil t)
        (string-trim (match-string 1))
      (file-name-base (or buffer-file-name (buffer-name))))))

(defun my/notes--files ()
  (cl-loop for dir in my/notes-directories
           for d = (expand-file-name dir)
           when (file-directory-p d)
           append (directory-files-recursively d "\\.md\\'")))

(defun my/notes--titles ()
  "Note titles (file base names) for wikilink completion."
  (delete-dups (mapcar #'file-name-base (my/notes--files))))

(defun my/notes-insert-wikilink ()
  "Pick a note and insert [[wikilink]]."
  (interactive)
  (let ((title (completing-read "Link: " (my/notes--titles))))
    (insert (format "[[%s]]" title))))

;; ---------------------------------------------------------------------------
;; Completion: /commands and [[wikilinks]]
;; ---------------------------------------------------------------------------
(defun my/notes--exit-status (args)
  "Extract completion status from exit-function ARGS.
Corfu calls exit-fns with (STR STATUS), the capf spec says (STATUS)."
  (if (memq (car args) '(finished sole exact)) (car args) (cadr args)))

(defun my/slash-completion-at-point ()
  "Complete /commands in markdown buffers."
  (when (and (derived-mode-p 'markdown-mode)
             (looking-back "\\(?:^\\|[ \t]\\)\\(/[a-z0-9_-]*\\)"
                           (line-beginning-position)))
    (let ((start (match-beginning 1)))
      (list start (point)
            (mapcar (lambda (c) (concat "/" (car c))) my/slash-commands)
            :exit-function
            (lambda (&rest args)
              (let ((status (my/notes--exit-status args))
                    (str (car args)))
                (when (memq status '(finished sole exact))
                  (let* ((typed (if (stringp str)
                                    (substring-no-properties str)
                                  (buffer-substring-no-properties start (point))))
                         (name (if (string-prefix-p "/" typed)
                                   (substring typed 1)
                                 typed))
                         (fn (cdr (assoc name my/slash-commands))))
                    (when fn
                      (delete-region start (point))
                      (funcall fn))))))))))

(defun my/wikilink-completion-at-point ()
  "Complete [[wikilinks]] to notes in the vaults."
  (when (and (derived-mode-p 'markdown-mode)
             (looking-back "\\[\\[\\([^][]*\\)" (line-beginning-position)))
    (let ((start (match-beginning 1)))
      (list start (point) (my/notes--titles)
            :exit-function
            (lambda (&rest args)
              (when (memq (my/notes--exit-status args) '(finished sole exact))
                (unless (looking-at "\\]\\]")
                  (insert "]]"))))))))

(defun my/notes--trigger ()
  "Pop completion right after typing `/` or `[[`."
  (cond
   ((and (eq (char-before) ?/)
         (looking-back "\\(?:^\\|[ \t]\\)/" (line-beginning-position)))
    (completion-at-point))
   ((and (eq (char-before) ?\[)
         (looking-back "\\[\\[" (line-beginning-position)))
    (completion-at-point))))

(defun my/notes--setup ()
  (setq-local completion-at-point-functions
              (append '(my/slash-completion-at-point
                        my/wikilink-completion-at-point)
                      completion-at-point-functions))
  (add-hook 'post-self-insert-hook #'my/notes--trigger nil t))

(add-hook 'markdown-mode-hook #'my/notes--setup)

;; ---------------------------------------------------------------------------
;; Daily notes / templates / search (macam Obsidian plugins)
;; ---------------------------------------------------------------------------
(defun my/notes-daily-note ()
  "Open (or create) today's daily note."
  (interactive)
  (let* ((dir (expand-file-name my/notes-daily-directory))
         (file (expand-file-name (format-time-string "%Y-%m-%d.md") dir)))
    (make-directory dir t)
    (find-file file)
    (when (string-empty-p (buffer-string))
      (insert "---\ntitle: \"" (format-time-string "%Y-%m-%d")
              "\"\ntags: [daily]\n---\n\n# "
              (format-time-string "%Y-%m-%d") "\n")
      (goto-char (point-max)))))

(defun my/notes-insert-template ()
  "Insert a template from `my/notes-templates-directory'."
  (interactive)
  (let ((dir (expand-file-name my/notes-templates-directory)))
    (unless (file-directory-p dir)
      (make-directory dir t)
      (user-error "Folder template kosong: %s — letak file .md kat situ dulu" dir))
    (let ((file (completing-read "Template: " (directory-files dir nil "\\.md\\'") nil t)))
      (insert-file-contents (expand-file-name file dir)))))

(defun my/notes-new-note ()
  "Create (or open) a note by name in the first vault."
  (interactive)
  (let ((name (read-string "Nama note: ")))
    (find-file (expand-file-name (concat name ".md")
                                (expand-file-name (car my/notes-directories))))))

(defun my/notes-search ()
  "Ripgrep across all vaults."
  (interactive)
  (consult-ripgrep (mapcar #'expand-file-name my/notes-directories)))

(defun my/notes-backlinks ()
  "Ripgrep the vaults for [[links]] to the current note."
  (interactive)
  (unless buffer-file-name
    (user-error "Buffer ni bukan file note"))
  (consult-ripgrep (mapcar #'expand-file-name my/notes-directories)
                   (concat "\\[\\["
                           (regexp-quote (file-name-base buffer-file-name)))))

(provide 'my-notes)
;;; my-notes.el ends here
