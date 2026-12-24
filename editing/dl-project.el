;;; dl-project.el --- projects / QOL  -*- lexical-binding: t; -*-
;;; Commentary: none

;; Auto parenthesis matching in code buffers.
(add-hook 'prog-mode-hook #'electric-pair-mode)

(use-package project
  :ensure nil
  :custom
  ;; Stop the root climb at a marker so a dir inside ~/.git isn't the
  ;; whole home repo, while keeping the VC backend (git ls-files). A
  ;; non-VC fallback lists via `find -L', which crawls symlinked
  ;; .direnv flake inputs and hangs.
  (project-vc-extra-root-markers
   '(".project" ".projectile" "flake.nix" "package.json" "go.mod" "Cargo.toml"))
  (project-mode-line t))           ; show project name in modeline

(defvar dl-project-use-otpp nil
  "Whether to use OTPP project tabs and automatically save their layouts.
Set this to t and re-evaluate this file to restore the previous behaviour.")


;; `otpp-override-mode' runs project commands in the *tab's* project, so
;; `project-find-file' ignores the project the current buffer is in.
;; These run a command against the buffer's own project instead.

(defun dl-project-call-here (command)
  "Call COMMAND interactively on the project inferred from `default-directory'.
Prompts for a project only when there is none.  Overrides the tab-root
rebinding of `otpp-override-mode'."
  (let ((project-current-directory-override default-directory))
    (call-interactively command)))

(defun my/project-find-file-here ()
  "Find a file in the project the current buffer belongs to."
  (interactive)
  (dl-project-call-here #'project-find-file))

;; project-x keeps a layout (window state + open files) per project root.
;; When to save is ours: its interval timer saved whichever project was
;; current, so at startup the fresh layout overwrote the saved one.
;; With OTPP enabled, save each project tab as it is left, and the current
;; one at exit — but never over a layout saved by an earlier session that
;; this one has not restored. Manual tabs use explicit project-x saves.

(declare-function project-x--project-root-key "project-x")
(declare-function project-x--session-entry "project-x")
(declare-function project-x--session-has-window-state-p "project-x")
(declare-function project-x-window-state-save "project-x")
(declare-function project-x-try-local "project-x")
(declare-function otpp-get-tab-root-dir "otpp")

(defvar dl-project--owned-layouts nil
  "Roots whose saved layout this session restored or wrote.")

(defun dl-project--own-layout (root)
  "Record that this session owns ROOT's saved layout."
  (cl-pushnew (project-x--project-root-key root) dl-project--owned-layouts
              :test #'equal))

(defun dl-project--note-restore (restore dir)
  "Call RESTORE on DIR; when it restores a layout, own it.
Normalize saved Dired paths so project-x can derive their buffer names."
  (when-let* ((entry (project-x--session-entry dir))
              (files (alist-get 'files entry)))
    (setf (alist-get 'files entry) (mapcar #'directory-file-name files)))
  (when (funcall restore dir)
    (dl-project--own-layout dir)
    t))

(defun dl-project--save-layout (root)
  "Save the frame's layout as ROOT's, unless it would lose an unrestored one."
  (when (or (member (project-x--project-root-key root) dl-project--owned-layouts)
            (not (project-x--session-has-window-state-p root)))
    (let ((default-directory root)
          (inhibit-message t)
          (message-log-max nil))
      (project-x-window-state-save))
    (dl-project--own-layout root)))

(defun dl-project--save-tab-layout (&rest _)
  "Save the current otpp tab's project layout, if the tab has a project."
  (when-let* ((root (otpp-get-tab-root-dir)))
    (dl-project--save-layout root)))

(defun dl-project--setup-project-x ()
  "Configure project-x for manual or OTPP tabs.
Drop its project detector: `project-vc-extra-root-markers' finds the
same roots, so one place defines them."
  (remove-hook 'project-find-functions #'project-x-try-local)
  (advice-add 'project-x--window-state-restore :around #'dl-project--note-restore)
  (if dl-project-use-otpp
      (progn
        (advice-add 'tab-bar-select-tab :before #'dl-project--save-tab-layout)
        (advice-add 'tab-bar-new-tab-to :before #'dl-project--save-tab-layout)
        (add-hook 'kill-emacs-hook #'dl-project--save-tab-layout -10))
    (advice-remove 'tab-bar-select-tab #'dl-project--save-tab-layout)
    (advice-remove 'tab-bar-new-tab-to #'dl-project--save-tab-layout)
    (remove-hook 'kill-emacs-hook #'dl-project--save-tab-layout)))

(use-package project-x
  :ensure nil
  :vc (:url "https://github.com/vmargb/project-x.git")
  :after project
  :custom (project-x-save-interval nil)
  :config
  (project-x-mode 1)
  (dl-project--setup-project-x))

(use-package otpp
  :ensure nil
  :vc (:url "https://github.com/abougouffa/one-tab-per-project.git")
  :after project
  :config
  (otpp-mode (if dl-project-use-otpp 1 -1))
  (otpp-override-mode (if dl-project-use-otpp 1 -1)))

(provide 'dl-project)
;;; dl-project.el ends here
