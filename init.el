;;; init.el --- basic setup -*- lexical-binding: t; -*-

;; Cmd = Meta, Option = Super (GUI only).
(when (eq system-type 'darwin)
  (setq ns-command-modifier        'meta
        ns-right-command-modifier  'meta
        ns-option-modifier         'super
        ns-right-option-modifier   'super))

;; Native compilation.  The bundled libgccjit asks for a macOS version that
;; does not exist unless told the real one.
(when (eq system-type 'darwin)
  (setenv "MACOSX_DEPLOYMENT_TARGET"
          (concat (car (split-string (shell-command-to-string
                                      "sw_vers -productVersion")
                                     "[.\n]"))
                  ".0")))
(setq native-comp-jit-compilation t
      native-comp-enable-subr-trampolines t
      native-comp-async-report-warnings-errors 'silent)

;; BSD ls has no --dired; use GNU ls when present.
(let ((gls (executable-find "gls")))
  (if gls
      (setq insert-directory-program gls)
    (setq dired-use-ls-dired nil)))

;; exec paths
(add-to-list 'exec-path "/Users/udeshya/go/bin")
(setenv "PATH" (concat "/Users/udeshya/go/bin:" (getenv "PATH")))

;; maximized, not fullscreen, so it stays on the current Space.
(add-to-list 'default-frame-alist '(fullscreen . maximized))
(add-to-list 'default-frame-alist '(vertical-scroll-bars . right))
(setf (alist-get 'font default-frame-alist) "Monaco-20")

(setq inhibit-startup-screen t
      ring-bell-function 'ignore
      backup-directory-alist `(("." . ,(expand-file-name "backups" user-emacs-directory)))
      auto-save-file-name-transforms
      `((".*" ,(expand-file-name "auto-save/" user-emacs-directory) t)))

(menu-bar-mode 1)
(tool-bar-mode -1)
(scroll-bar-mode -1)
(column-number-mode 1)
(setq display-line-numbers-type 'relative)
(global-display-line-numbers-mode 1)
(electric-pair-mode 1)
(show-paren-mode 1)
(savehist-mode 1)
(fido-vertical-mode 1)
(setq-default indent-tabs-mode nil tab-width 4)
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file t)
(setopt display-line-numbers-width-start t)
;; C-s past the last match wraps to the top at once instead of needing a second C-s.
(setopt isearch-wrap-pause 'no-ding)
;; With text selected, C-s/C-r start with that text as the search string.
(add-hook 'isearch-mode-hook
          (lambda ()
            (when (use-region-p)
              (let ((text (buffer-substring-no-properties (region-beginning) (region-end))))
                (deactivate-mark)
                (isearch-yank-string text)))))
(put 'narrow-to-region 'disabled nil)
(put 'narrow-to-page 'disabled nil)

;; Fixed socket path, so emacsclient finds the daemon whatever TMPDIR is.
(setq server-socket-dir (expand-file-name "server" user-emacs-directory))
(require 'server)
(unless (server-running-p)
  (server-start))

;; Pull a newly created client frame to the front.
(add-hook 'server-after-make-frame-hook
          (lambda () (select-frame-set-input-focus (selected-frame))))

(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)

;;----- ud-custom functions----
(defun ud-initel ()
  (interactive)
  (find-file "~/.emacs.d/init.el"))

(defun ud-kill-buffer ()
  (interactive)
  (kill-buffer (current-buffer)))
(keymap-global-set "C-x k" 'ud-kill-buffer)

;; Nepali calendar
(defun ud-nepcal ()
  (interactive)
  (let ((buf (generate-new-buffer "*Nepali Calendar*")))
    (shell-command "nepdate cal -e" buf)
    (other-window 1)
    (ansi-color-apply-on-region (point-min) (point-max))
    (view-mode 1)))

(defun ud-kill-all-other-buffers()
  (interactive)
  (dolist (buffer (buffer-list)) (unless (eql buffer (current-buffer)) (kill-buffer buffer))))

;; --- packages ---

(require 'package)
(unless package-archive-contents (package-refresh-contents))
(setq use-package-always-ensure t)
(setq package-selected-packages
      '(auctex cdlatex gruvbox-theme markdown-mode markdown-preview-mode
        move-text org-appear org-autolist org-fragtog org-modern org-roam
        org-roam-ui ultra-scroll))

;; smooth scrolling
(use-package ultra-scroll
  :init
  (setq scroll-conservatively 101
        scroll-margin 0)
  :config
  (ultra-scroll-mode 1))

;; M-<up> / M-<down> move the line or region.
(use-package move-text
  :config (move-text-default-bindings))

;; C-c C-c l/p/m: live preview, browser preview, HTML.  Needs pandoc.
(use-package markdown-mode
  :mode (("\\.md\\'"       . gfm-mode)
         ("\\.markdown\\'" . markdown-mode))
  :custom
  (markdown-command
   (concat (executable-find "pandoc")
           " --from=gfm --to=html5 --standalone --mathjax --highlight-style=pygments"))
  (markdown-fontify-code-blocks-natively t)
  (markdown-live-preview-delete-export 'delete-on-destroy))

;; As-you-type preview in the browser; markdown-live-preview-mode saves the file.
(use-package markdown-preview-mode
  :after markdown-mode
  :bind (:map markdown-mode-map ("C-c C-c v" . markdown-preview-mode)))

;; Needs `brew install libvterm'.  C-c C-t: copy mode.
(use-package vterm
  :custom (vterm-always-compile-module t))

(defun ud-vt ()
  "Switch to a vterm buffer, creating one if there is none.
With several, choose by name."
  (interactive)
  (let ((bufs (seq-filter (lambda (b)
                            (eq (buffer-local-value 'major-mode b) 'vterm-mode))
                          (buffer-list))))
    (pcase (length bufs)
      (0 (vterm))
      (1 (switch-to-buffer (car bufs)))
      (_ (switch-to-buffer
          (completing-read "vterm: " (mapcar #'buffer-name bufs) nil t))))))

(defun ud-vt-new ()
  "Create a new vterm buffer, even if others exist."
  (interactive)
  (vterm t))

(global-set-key (kbd "C-c v v") #'ud-vt)
(global-set-key (kbd "C-c v n") #'ud-vt-new)

(defun ud-reload-config ()
  "Re-evaluate init.el in the running Emacs."
  (interactive)
  (load user-init-file nil t)
  (message "Reloaded %s" (abbreviate-file-name user-init-file)))

;; themes
(use-package ef-themes)

;; light
;; ef-melissa-light
;; ef-arcadia
;; ef-arbutus
;; ef-summer
;; ef-spring
;; ef-reverie
;; ef-orange

;; dark
;; ef-autumn
;; ef-elea-dark
;; ef-dream
;; ef-bio
;; ef-trio-dark
;; ef-symbiosis
;; ef-owl (plain)
(load-theme 'leuven-dark t)

;;;;;; zettelkasten ;;;;;;

;; C-c n: notes.  C-c d: Devanagari.  C-c m: math.
(require 'cl-lib)

;; र + virama + ZWJ, so the next consonant joins as र्‍य rather than र्य.
(defun ud-insert-half-ra ()
  "Insert र् + ZWJ (half-ra form), ready to be followed by a consonant."
  (interactive)
  (insert "र्‍"))

(defun ud-insert-inline-math ()
  "Insert \\( \\) with point in the middle."
  (interactive)
  (insert "\\(  \\)")
  (backward-char 3))

(defun ud-insert-display-math ()
  "Insert \\[ and \\] on separate lines, with point on the empty line between."
  (interactive)
  (insert "\\[\n\n\\]")
  (forward-line -1))

(defun ud-org-babel-run-to-side ()
  "Run the src block at point and show its output in a side window."
  (interactive)
  (let* ((start (float-time))
         (err nil)
         (out (cl-letf (((symbol-function 'org-babel-eval-error-notify)
                         (lambda (_code stderr) (setq err stderr)))
                        (inhibit-message t))
                (org-babel-execute-src-block
                 nil nil '((:results . "output silent")))))
         (elapsed (- (float-time) start))
         (buf (get-buffer-create "*Babel Output*")))
    (with-current-buffer buf
      (special-mode)
      (let ((inhibit-read-only t))
        (erase-buffer)
        (insert (or out "") (or err ""))))
    (select-window
     (display-buffer buf '(display-buffer-in-side-window
                           (side . right) (window-width . 0.4))))
    (message (if err "Failed, took %.2fs" "Evaluated, took %.2fs") elapsed)))

;; org mode
(use-package org
  :hook (org-mode . visual-line-mode)
  :bind (:map org-mode-map
              ("C-c r" . ud-org-babel-run-to-side)
              ("C-c d h r" . ud-insert-half-ra)
              ("C-c m i"   . ud-insert-inline-math)
              ("C-c m d"   . ud-insert-display-math)
              ;; Unbound: it adds files to the agenda list behind your back.
              ("C-c [" . nil)
              ("C-c ]" . nil))
  ;; C-c a opens the agenda (a: dated items, t: every TODO).  It reads the todo
  ;; file and the daily notes, not the rest of the vault.  Set here rather than
  ;; via Customize so custom.el does not carry it.
  :custom ((org-pretty-entities t)
           (org-agenda-files '("~/Documents/todos.org"
                               "~/Documents/cannonical.org"
                               "~/Documents/org-roam/daily"))
;; Swapped from the defaults: t is the agenda plus every TODO, n is only the TODOs.
           (org-agenda-custom-commands
            '(("t" "Agenda and all TODOs" ((agenda "") (alltodo "")))
              ("n" "All TODOs" alltodo "")))
           (org-clock-sound (expand-file-name "sounds/bell.wav" user-emacs-directory))
;; "auto" looks for "python", which is not installed.
           (org-babel-python-command "python3")
           (org-confirm-babel-evaluate nil)
;; A :DIR: line in a note's top drawer then covers every heading in it, so
;; attaching (or yank-media) never gives a heading an :ID: and a node of its own.
           (org-use-property-inheritance '("DIR")))
  :config
  (org-babel-do-load-languages 'org-babel-load-languages
                               '((emacs-lisp . t) (python . t) (shell . t))))

;; 2cm margins on every LaTeX/PDF export, so notes need no #+latex_header.
(with-eval-after-load 'ox-latex
  (add-to-list 'org-latex-packages-alist '("margin=2cm" "geometry")))

;; Kept outside the org-roam vault.
(defun ud-org-todo ()
  "Open the todo file."
  (interactive)
  (find-file "~/Documents/todos.org"))
(global-set-key (kbd "C-c a") #'org-agenda)

(global-set-key (kbd "C-c c") #'org-capture)
(setq org-capture-templates
      '(("t" "Task" entry (file "~/Documents/todos.org")
         "* TODO %?\n  %a")))

;; appearance
(setq org-hide-emphasis-markers t
      org-pretty-entities t           ; \alpha -> α, no LaTeX needed
;; Keep _{} ^{} visible so empty cdlatex templates show their braces.
      org-pretty-entities-include-sub-superscripts nil)

;; latex is not on launchd's PATH.  Guarded so reloads do not stack copies.
(let ((texbin "/Library/TeX/texbin"))
  (when (file-directory-p texbin)
    (add-to-list 'exec-path texbin)
    (unless (member texbin (split-string (getenv "PATH") ":"))
      (setenv "PATH" (concat texbin ":" (getenv "PATH"))))))

;; math: SVG previews stay sharp.  Needs org loaded first.
(with-eval-after-load 'org
  (setq org-preview-latex-default-process 'dvisvgm)
  (plist-put org-format-latex-options :scale 1.6))

(use-package org-fragtog
  :hook (org-mode . org-fragtog-mode))

(use-package cdlatex
  :hook (org-mode . org-cdlatex-mode))

(use-package org-modern
  :hook (org-mode . org-modern-mode)
  :custom ((org-modern-star 'replace)
           (org-modern-list '((?- . "•") (?+ . "◦") (?* . "–")))))

;; RET continues a list; RET on an empty item ends it.
(use-package org-autolist
  :hook (org-mode . org-autolist-mode))

(use-package org-appear
  :hook (org-mode . org-appear-mode)
  :custom (org-appear-autoemphasis t))

;; Extract the subtree into its own file without the filename prompt.
(require 'cl-lib)
(defun ud-org-roam-extract-subtree ()
  "Extract the subtree at point into its own file, no prompt."
  (interactive)
  (let ((source (buffer-file-name (buffer-base-buffer))))
;; The node must be indexed during the call, or ${slug} fails.
    (cl-letf (((symbol-function 'read-file-name)
               (lambda (_prompt &optional dir default-filename &rest _)
                 (expand-file-name (or default-filename "") dir))))
      (let ((org-roam-db-node-include-function (lambda () t)))
        (org-roam-extract-subtree)))
;; Clear the row first, or the re-index is a no-op.
    (when source
      (org-roam-db-clear-file source)
      (org-roam-db-update-file source))))

(defun ud-org-roam-search (regexp)
  "Search the text of every note for REGEXP."
  (interactive "sSearch notes: ")
  (require 'org-roam)
  (let ((default-directory org-roam-directory))
    (grep (format "rg --line-number --with-filename --no-heading --smart-case --color=never %s"
                  (shell-quote-argument regexp)))))

(defun ud-org-roam-delete-note ()
  "Delete the file of a note chosen by title, after showing its backlinks."
  (interactive)
  (require 'org-roam)
  (let* ((node (org-roam-node-read nil nil nil t "Delete note: "))
         (file (org-roam-node-file node))
         (title (org-roam-node-title node))
         (sources (delete-dups
                   (mapcar (lambda (b)
                             (org-roam-node-title (org-roam-backlink-source-node b)))
                           (org-roam-backlinks-get node :unique t)))))
    (unless (zerop (org-roam-node-level node))
      (user-error "\"%s\" is a heading inside %s, not its own file"
                  title (file-name-nondirectory file)))
;; Confirm only when links would break.
    (if (and sources
             (not (yes-or-no-p
                   (format "%d note(s) link to \"%s\" (%s) -- those links will break.  Delete anyway? "
                           (length sources) title (string-join sources ", ")))))
        (message "Kept \"%s\"" title)
      (delete-file file t)                ; t = macOS Trash, recoverable
      (message "Trashed %s%s" (file-name-nondirectory file)
               (if sources (format " -- %d broken link(s)" (length sources)) "")))))

(use-package org-roam
  :custom ((org-roam-directory (file-truename "~/Documents/org-roam"))
;; Every new note gets its own attachment folder, data/<title-slug>.
           (org-roam-capture-templates
            '(("d" "default" plain "%?"
               :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                                  ":PROPERTIES:\n:DIR:      data/${slug}\n:END:\n#+title: ${title}\n")
               :unnarrowed t))))
  :bind (("C-c n j" . org-roam-dailies-goto-today)
         ("C-c n f" . org-roam-node-find)
         ("C-c n i" . org-roam-node-insert)
         ("C-c n e" . ud-org-roam-extract-subtree)
         ("C-c n d" . org-roam-dailies-goto-date)
         ("C-c n c" . org-roam-capture)
         ("C-c n s" . ud-org-roam-search))
  :config
;; Keep daily notes out of the database.
  (setq org-roam-db-node-include-function
        (lambda ()
          (not (string-prefix-p (expand-file-name "daily/" org-roam-directory)
                                (or (buffer-file-name (buffer-base-buffer)) "")))))
  (org-roam-db-autosync-mode))

;; M-x org-roam-ui-mode serves the graph at http://127.0.0.1:35901.
(use-package org-roam-ui
  :after org-roam)

;; Open new frames on today's daily note.
(defun zettelkasten--today-buffer ()
  "Return the buffer of today's daily note, creating the file if absent.
Falls back to *scratch* on any error, so a broken note or an org-roam
problem can never leave you staring at an unusable frame."
  (or (ignore-errors
        (require 'org-roam)
        (save-window-excursion
          (org-roam-dailies-goto-today)
          (current-buffer)))
      (get-scratch-buffer-create)))

(setq initial-buffer-choice #'zettelkasten--today-buffer)

;;;;;; cheatsheet ;;;;;;

;; C-c ? lists every ud- command; helpers are cheatsheet-- so they stay out.

(defconst cheatsheet-buffer-name "*My Commands*"
  "Name of the buffer the cheatsheet renders into.")

(defun cheatsheet--symbols ()
  "Every ud- function, sorted by name."
  (let (syms)
    (mapatoms
     (lambda (sym)
       (when (and (fboundp sym)
                  (string-prefix-p "ud-" (symbol-name sym)))
         (push sym syms))))
    (sort syms (lambda (a b) (string< (symbol-name a) (symbol-name b))))))

(defun cheatsheet--key (sym)
  "Key sequence bound to SYM as a string, empty if it has none.
Only meaningful for commands, and resolved against the keymaps active
in the buffer the cheatsheet was called from -- so a binding local to
some other major mode will not show up here."
  (if-let* ((keys (and (commandp sym) (where-is-internal sym nil t))))
      (propertize (key-description keys) 'face 'help-key-binding)
    ""))

(defun cheatsheet--summary (sym)
  "First line of SYM's docstring, or a note that there is not one."
  (let ((doc (ignore-errors (documentation sym t))))
    (if (and doc (not (string-empty-p (string-trim doc))))
        (car (split-string doc "\n" t))
      (propertize "no docstring" 'face 'shadow))))

(defun cheatsheet--key< (a b)
  "Order entries A and B so bound commands sort before unbound ones.
Within each group the order is alphabetical by key sequence."
  (let ((ka (aref (cadr a) 0))
        (kb (aref (cadr b) 0)))
    (cond ((string-empty-p ka) nil)
          ((string-empty-p kb) t)
          (t (string< ka kb)))))

(defun cheatsheet--entries ()
  "Build `tabulated-list-entries' for the ud- functions.
Call this in the buffer you want key bindings resolved against, not in
the cheatsheet buffer itself."
  (mapcar (lambda (sym)
            (list sym
                  (vector (cheatsheet--key sym)
                          (propertize (symbol-name sym)
                                      'face 'font-lock-function-name-face)
                          (cheatsheet--summary sym))))
          (cheatsheet--symbols)))

(defvar-keymap cheatsheet-mode-map
  :doc "Keymap for `cheatsheet-mode'."
  "RET" #'cheatsheet-describe)

(define-derived-mode cheatsheet-mode tabulated-list-mode "Commands"
  "Major mode for the ud- command cheatsheet.
\\<cheatsheet-mode-map>\\[quit-window] closes the window, \
\\[cheatsheet-describe] describes the function on the current line."
  (setq tabulated-list-format [("Key" 11 cheatsheet--key<)
                               ("Command" 35 t)
                               ("What it does" 0 t)]
        tabulated-list-padding 1
        ;; Sort so the commands that have a shortcut come first; a plain
        ;; string sort would put the empty Key cells on top instead.
        tabulated-list-sort-key '("Key" . nil))
  (tabulated-list-init-header))

(defun cheatsheet-describe ()
  "Describe the function on the current cheatsheet line."
  (interactive)
  (if-let* ((sym (tabulated-list-get-id)))
      (describe-function sym)
    (user-error "No function on this line")))

;;;###autoload
(defun ud-shortcuts-cheatsheet ()
  "List my ud- commands with their key bindings and one-line summaries.
Opens a side window on the right; q closes it, RET describes the
function on the current line.  The list is regenerated on every call, so
newly written ud- functions show up without registering them anywhere."
  (interactive)
  ;; Resolve bindings here, while the original buffer is still current --
  ;; inside the cheatsheet buffer only its own keymaps would be active.
  (let ((entries (cheatsheet--entries))
        (buf (get-buffer-create cheatsheet-buffer-name)))
    (with-current-buffer buf
      (cheatsheet-mode)
      (setq tabulated-list-entries entries)
      ;; g re-scans instead of redrawing a stale list.
      (add-hook 'tabulated-list-revert-hook
                (lambda () (setq tabulated-list-entries (cheatsheet--entries)))
                nil t)
      (tabulated-list-print))
    (select-window
     (display-buffer-in-side-window
      buf '((side . right) (window-width . 76) (slot . 0))))
    (message "%d ud- command(s).  q to close, RET to describe, g to refresh"
             (length entries))))

(global-set-key (kbd "C-c ?") #'ud-shortcuts-cheatsheet)
