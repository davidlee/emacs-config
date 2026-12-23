;;; dl-core.el --- basic setup -*- lexical-binding: t; -*-

;; https://github.com/rougier/nano-emacs/blob/master/nano-defaults.el

(use-package emacs
  :ensure nil
  :custom
  ;; performance
  (gc-cons-threshold 50000000)
  (large-file-warning-threshold 100000000)
  (load-prefer-newer t) ; new bytecode pls
  (initial-major-mode 'fundamental-mode)
  (initial-scratch-message "")
  (bidi-paragraph-direction 'left-to-right)

  (sentence-end-double-space nil) ; no

  ;; Identity
  (user-full-name "David Lee")
  (user-mail-address "dav@davlee.com")

  ;; put custom vars from configurators somewhere other than my init.el
  (custom-file (locate-user-emacs-file "custom-vars.el"))

  (standard-indent 2) ; this is the way

  ;; better defaults
  (save-interprogram-paste-before-kill t)
  (apropos-do-all t)
  (mouse-yank-at-point t)
  (require-final-newline t)
  (visible-bell t)
  (load-prefer-newer t)
  (backup-by-copying t)
  ;; (frame-inhibit-implied-resize t)
  (read-file-name-completion-ignore-case t)
  (read-buffer-completion-ignore-case t)
  (completion-ignore-case t)
  (confirm-kill-processes nil)
  ;; One person, one keyboard: a prompt open in one daemon frame (tty or
  ;; GUI) must not lock input to frames on other terminals ("Frame is
  ;; locked").  See (emacs) Multiple Displays.
  (multiple-terminals-merge-keyboards t)
  ;; M-& / dired &: a busy command gets a sibling buffer, no prompt;
  ;; the output buffer appears only once there is output.
  (async-shell-command-buffer 'new-buffer)
  (async-shell-command-display-buffer nil)
  (use-short-answers t)
  (remember-data-file "~/notes/remember.txt")
  ;; (ediff-window-setup-function 'ediff-setup-windows-plain)
  (register-preview t)
  ;; AU / calendar
  (calendar-holidays australia-holidays-for-vic)
  (australia-holidays-january-26-label "Invasion Day")
  (calendar-latitude [37 48 south])
  (calendar-longitude [144 57 east])
  (calendar-location-name "Melbourne, AU")
  (calendar-mark-holidays-flag t)
  (calendar-mark-today t)

  ;; (text-mode-ispell-word-completion nil)
  (read-extended-command-predicate #'command-completion-default-include-p)

  :config
  ;; don't warn when loading stuff from custom-vars.el
  (load custom-file 'noerror 'nomessage)

  :init
  ;; systemd service is running - no need to start our own server
  ;; (server-start)

  (require 'org-protocol)) ; emacsclient

;; M-x proced: colour PIDs, users, CPU / memory columns.
(use-package proced
  :ensure nil
  :custom (proced-enable-color-flag t))

;; Shell / REPL buffers (shell, ielm, inferior-*): trim the oldest lines
;; after each output batch so a runaway process can't bloat the buffer.
(declare-function comint-truncate-buffer "comint")
(use-package comint
  :ensure nil
  :custom (comint-buffer-maximum-size 65536) ; lines
  :config (add-hook 'comint-output-filter-functions #'comint-truncate-buffer))

;; emacsclient forwards its own $DISPLAY (":0", courtesy of xwayland-satellite)
;; and server.el passes that name straight to `make-frame-on-display'.  GDK
;; cannot reach a Wayland socket called ":0", so it silently falls back to X11
;; and pure-GTK Emacs warns that the configuration is unsupported.  Name the
;; client's Wayland display instead; tty and real X clients are untouched.
(defun dl-core--prefer-wayland-display (create display nowait proc parent-id
                                               &optional parameters)
  "Call CREATE with the client's Wayland display in place of DISPLAY."
  (let ((wayland (and (featurep 'pgtk)
                      (getenv-internal "WAYLAND_DISPLAY"
                                       (process-get proc 'env)))))
    (funcall create
             (if (and wayland (string-prefix-p "wayland-" wayland))
                 wayland
               display)
             nowait proc parent-id parameters)))

(advice-add 'server-create-window-system-frame
            :around #'dl-core--prefer-wayland-display)

(autoload 'zap-up-to-char "misc"
  "Kill up to, but not including ARGth occurrence of CHAR." t)

(use-package wgrep)

(require 'uniquify)
(setopt uniquify-buffer-name-style 'forward)

(use-package atomic-chrome
  :config
  (setq atomic-chrome-extension-type-list '(ghost-text))
  (setq atomic-chrome-default-major-mode 'markdown-mode)
  (setq atomic-chrome-buffer-open-style 'frame)
  (setq atomic-chrome-enable-auto-update t)
  (setq atomic-chrome-enable-bidirectional-edit t)
  (atomic-chrome-start-server))

;; Avoid Corfu/ispell crashing GhostText buffers.
;; (defun my-atomic-chrome-setup ()
;;   (setq-local completion-at-point-functions
;;     (remove #'ispell-completion-at-point
;;       completion-at-point-functions)))

;; (add-hook 'atomic-chrome-edit-mode-hook #'my-atomic-chrome-setup)

;; Optional, only if you have this file:
;;(when (file-exists-p "/usr/share/dict/words")
;;  (setq ispell-alternate-dictionary "/usr/share/dict/words"))

(defun load-init ()
  (interactive)
  (load-file (expand-file-name "init.el" user-emacs-directory)))

;; /tmp/emacs.XXXX/ for temp files
(defconst emacs-tmp-dir
  (expand-file-name (format "emacs.%d" (user-uid)) temporary-file-directory))
(setq backup-directory-alist
      `((".*" . ,emacs-tmp-dir)))
(setq auto-save-file-name-transforms
      `((".*" ,emacs-tmp-dir t)))
(setq auto-save-list-file-prefix
      emacs-tmp-dir)

(defun dl-core--make-parent-directory-maybe (filename &optional _wildcards)
  "Create parent directory of FILENAME if it doesn't exist."
  (unless (file-exists-p filename)
    (let ((dir (file-name-directory filename)))
      (unless (file-exists-p dir)
        (make-directory dir t)))))

(advice-add 'find-file :before #'dl-core--make-parent-directory-maybe)

(provide 'dl-core)
;;; dl-core.el ends here
