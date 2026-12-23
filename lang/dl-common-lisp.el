;;; dl-common-lisp.el --- Common Lisp: SLY -*- lexical-binding: t; -*-

;;; Commentary:

;; SLY (emacs.nix) is the Common Lisp IDE: M-x sly starts an SBCL and
;; connects its REPL; M-x sly-connect attaches to a slynk server that
;; is already running.  SLY ships its own slynk, so projects need no
;; Lisp-side setup.
;;
;; `sbcl' and the ASDF registry (CL_SOURCE_REGISTRY) come from the
;; project's devshell through envrc; there is no global sbcl.  SLY
;; starts SBCL from a fresh buffer, so `sly' is given the env of the
;; buffer it is called from: run it from a file or dired buffer inside
;; the project.

;;; Code:

(declare-function envrc-propagate-environment "envrc")
(declare-function sly-load-file "sly")

(use-package sly
  :defer t                              ; autoloads claim lisp-mode
  :custom
  (inferior-lisp-program "sbcl")
  :init
  (advice-add 'sly :around #'envrc-propagate-environment))

(add-hook 'lisp-mode-hook #'puni-mode)

(defun dl-orrery-load ()
  "Start orrery, or re-apply its config, in the connected Lisp.
Also show the config file, unless a buffer already visits it."
  (interactive)
  (let ((file (expand-file-name "~/.config/orrery/init.lisp")))
    (unless (get-file-buffer file)
      (display-buffer (find-file-noselect file)))
    (sly-load-file file)))

(provide 'dl-common-lisp)
;;; dl-common-lisp.el ends here
