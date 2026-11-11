;;; dl-janet-test.el --- ert tests for dl-janet -*- lexical-binding: t; -*-

;; Run: `just check' (dl-test scans test/), or M-x ert RET dl-janet RET.

(require 'ert)
(require 'cl-lib)
(require 'use-package)
(require 'envrc)
(require 'apheleia)

(declare-function ajrepl "ajrepl")
(declare-function my/janet-connect-netrepl "dl-janet")

;; Special, so the helper's `let' isolates the hook dl-janet adds to.
(defvar janet-ts-mode-hook)

(defun dl-janet-test--load (grammar-p body)
  "Load dl-janet as if GRAMMAR-P said janet-simple exists, then call BODY.
BODY receives the (PACKAGE . REVISION) pairs dl-janet asked `:vc' to
install, sorted by package.  Nothing
is cloned; the hook, formatter tables and `ajrepl' advice are restored."
  (let ((load-prefer-newer t)
        (installed nil)
        (janet-ts-mode-hook nil)
        (apheleia-formatters (copy-tree apheleia-formatters))
        (apheleia-mode-alist (copy-tree apheleia-mode-alist)))
    (cl-letf (((symbol-function 'treesit-language-available-p)
               (lambda (&rest _) grammar-p))
              ((symbol-function 'use-package-vc-install)
               (lambda (arg &rest _)
                 (push (cons (nth 0 arg) (nth 2 arg)) installed)))
              ;; Stands in for ajrepl: reports the env a new buffer sees.
              ((symbol-function 'ajrepl)
               (lambda () (interactive) (default-value 'exec-path))))
      (unwind-protect
          ;; Source, not .elc: compiled `:vc' installs at compile time.
          (progn (load (locate-library "dl-janet.el") nil t)
                 (funcall body (sort installed
                                     (lambda (a b) (string< (car a) (car b))))))
        (advice-remove 'ajrepl #'envrc-propagate-environment)))))

(ert-deftest dl-janet/installs-the-stack-with-the-grammar ()
  "Hosts with the janet-simple grammar get the mode, REPLs and checker."
  (dl-janet-test--load
   t (lambda (installed)
       (should (equal (mapcar #'car installed)
                      '(ajrepl ajsc flycheck-janet janet-ts-mode)))
       (should (memq 'ajrepl-interaction-mode janet-ts-mode-hook)))))

(ert-deftest dl-janet/tracks-upstream-head ()
  "sogaiu never bumps Version:, so the last release is years stale."
  (dl-janet-test--load
   t (lambda (installed)
       (should installed)
       ;; `:rev :newest' normalises to nil; omitting `:rev' to `:last-release'.
       (should-not (rassq :last-release installed)))))

(ert-deftest dl-janet/skips-without-the-grammar ()
  "`janet-ts-mode' errors on visit without its grammar, so skip it all."
  (dl-janet-test--load
   nil (lambda (installed)
         (should-not installed)
         (should-not janet-ts-mode-hook)
         (should-not (alist-get 'janet-ts-mode apheleia-mode-alist)))))

(ert-deftest dl-janet/repl-sees-the-buffer-devshell ()
  "The REPL buffer gets the project's `janet' and JANET_PATH from envrc."
  (dl-janet-test--load
   t (lambda (_)
       (with-temp-buffer
         (setq-local envrc-mode t
                     exec-path '("/devshell/bin"))
         (should (equal (ajrepl) '("/devshell/bin")))))))

(ert-deftest dl-janet/formats-with-janet-format ()
  "Janet buffers format with spork's janet-format, over stdin."
  (dl-janet-test--load
   t (lambda (_)
       (should (eq (alist-get 'janet-ts-mode apheleia-mode-alist)
                   'janet-format))
       (should (equal (alist-get 'janet-format apheleia-formatters)
                      '("janet-format"))))))

(defun dl-janet-test--connect (ajsc-fn)
  "Run `my/janet-connect-netrepl' from an ajrepl buffer, AJSC-FN as `ajsc'.
Return the interaction modes left on, as (AJREPL-ON AJSC-ON)."
  (let ((ajrepl-on t) (ajsc-on nil))
    (cl-letf (((symbol-function 'ajsc) ajsc-fn)
              ((symbol-function 'ajrepl-interaction-mode)
               (lambda (arg) (setq ajrepl-on (> arg 0))))
              ((symbol-function 'ajsc-interaction-mode)
               (lambda (arg) (setq ajsc-on (> arg 0)))))
      (ignore-errors (my/janet-connect-netrepl)))
    (list ajrepl-on ajsc-on)))

(ert-deftest dl-janet/netrepl-takes-over-the-buffer-keys ()
  "Connecting to a netrepl hands the buffer's eval keys from ajrepl to ajsc."
  (dl-janet-test--load
   t (lambda (_)
       (should (equal (dl-janet-test--connect
                       (lambda (ep) (interactive (list "localhost:9365")) ep))
                      '(nil t))))))

(ert-deftest dl-janet/failed-netrepl-connect-keeps-ajrepl ()
  "A refused connection leaves the stdio REPL keys in place."
  (dl-janet-test--load
   t (lambda (_)
       (should (equal (dl-janet-test--connect
                       (lambda (_) (interactive (list "localhost:9365"))
                         (error "Failed to connect")))
                      '(t nil))))))

(provide 'dl-janet-test)
;;; dl-janet-test.el ends here
