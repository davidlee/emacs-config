;;; dl-janet.el --- Janet -*- lexical-binding: t; -*-

;;; Commentary:

;; sogaiu's Janet tooling, per
;; github.com/sogaiu/janet-editor-and-tooling-info (doc/emacs.md):
;;
;;   janet-ts-mode   major mode on the janet-simple grammar (emacs.nix)
;;   ajrepl          stdio REPL, on in every Janet buffer.  M-x ajrepl
;;                   starts it; C-c C-z switch, C-x C-e last sexp,
;;                   C-M-x top level, C-c C-r region, C-c C-b buffer
;;   ajsc            client for spork's netrepl, a REPL inside a running
;;                   program.  `my/janet-connect-netrepl' connects and
;;                   hands the buffer's keys over: C-c C-z, C-c C-e sexp,
;;                   C-c C-r, C-c C-b
;;   flycheck-janet  `janet -n -k' checker, reaching Flymake through
;;                   flymake-flycheck (dev/dl-diagnostics.el)
;;   janet-format    spork's formatter, run by apheleia on save
;;
;; `janet', `janet-format' and JANET_PATH come from the project's
;; devshell through envrc; there is no global janet.  The checker and
;; formatter run from the Janet buffer, so they see its env; the stdio
;; REPL starts in a fresh buffer, so it is given that env explicitly.
;;
;; `janet-ts-mode' signals an error on visit without its grammar, so
;; hosts lacking the grammar (Guix) skip the whole stack.

;;; Code:

(declare-function ajsc "ajsc")
(declare-function ajsc-interaction-mode "ajsc")
(declare-function ajrepl-interaction-mode "ajrepl")
(declare-function envrc-propagate-environment "envrc")
(defvar apheleia-formatters)
(defvar apheleia-mode-alist)

(when (treesit-language-available-p 'janet-simple)

  (use-package janet-ts-mode
    :vc (:url "https://github.com/sogaiu/janet-ts-mode" :rev :newest)
    :defer t)                           ; autoloads claim .janet / .jdn

  (use-package ajrepl
    :vc (:url "https://github.com/sogaiu/ajrepl" :rev :newest)
    :hook (janet-ts-mode . ajrepl-interaction-mode)
    :init
    (advice-add 'ajrepl :around #'envrc-propagate-environment))

  (use-package ajsc
    :vc (:url "https://github.com/sogaiu/a-janet-spork-client" :rev :newest)
    :defer t)

  (use-package flycheck-janet
    :vc (:url "https://github.com/sogaiu/flycheck-janet" :rev :newest)
    :after flycheck)

  (with-eval-after-load 'apheleia
    (setf (alist-get 'janet-format apheleia-formatters) '("janet-format")
          (alist-get 'janet-ts-mode apheleia-mode-alist) 'janet-format)))

(defun my/janet-connect-netrepl ()
  "Connect to a spork netrepl and send this buffer's code there.
ajrepl and ajsc bind the same keys, so on a successful connection
this buffer swaps `ajrepl-interaction-mode' for `ajsc-interaction-mode'.
Start the server in the program with
\(import spork/netrepl) (netrepl/server); it listens on localhost:9365."
  (interactive)
  (call-interactively #'ajsc)
  (ajrepl-interaction-mode -1)
  (ajsc-interaction-mode 1))

(provide 'dl-janet)
;;; dl-janet.el ends here
