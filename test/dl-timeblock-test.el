;;; dl-timeblock-test.el --- Journal timeblocks -*- lexical-binding: t; -*-

(require 'ert)
(require 'cl-lib)
(require 'dl-timeblock)

(ert-deftest dl-timeblock/capture-and-edit ()
  (with-temp-buffer
    (org-mode)
    (setq buffer-file-name (my/timeblock--today-file))
    (insert "* Plan\n\n* Log\nExisting log.\n")
    (cl-letf (((symbol-function 'my/timeblock--round-now) (lambda () 1050)))
      (goto-char (my/timeblock--insert nil 30 "Design")))
    (goto-char (my/timeblock--insert nil 120 "Clean"))
    (let ((blocks (my/timeblock--read-blocks)))
      (should (equal (mapcar (lambda (block) (plist-get block :start)) blocks)
                     '(1050 1080)))
      (should-not (my/timeblock--overlap-p (car blocks) blocks)))
    (my/timeblock-toggle-pinned)
    (my/timeblock-resize "1h")
    (my/timeblock-move "17:45")
    (let* ((blocks (my/timeblock--read-blocks))
           (last (car (last blocks))))
      (should (plist-get last :pinned))
      (should (= (plist-get last :end) 1125))
      (should (my/timeblock--overlap-p last blocks))
      (should (string-suffix-p "* Log\nExisting log.\n" (buffer-string))))))

(ert-deftest dl-timeblock/input ()
  (should (equal (my/timeblock--input "17:30 30m Design") '(1050 30 "Design")))
  (should (equal (my/timeblock--input "1h30m Design") '(nil 90 "Design")))
  (should-error (my/timeblock--input "25:00 30m Design") :type 'user-error)
  (should-error (my/timeblock--input "0m Design") :type 'user-error))

(ert-deftest dl-timeblock/publish-saved-journal ()
  (let* ((directory (make-temp-file "timeblock-test-" t))
         (dl-notes-journal-dir directory)
         (my/timeblock-snapshot-file (expand-file-name "timeblocks.json" directory))
         (my/timeblock--published-date nil)
         (date (format-time-string "%Y-%m-%d"))
         (journal (my/timeblock--today-file)))
    (unwind-protect
        (progn
          (my/timeblock-publish)
          (with-temp-buffer
            (insert-file-contents my/timeblock-snapshot-file)
            (should (equal (gethash "blocks" (json-parse-buffer)) [])))
          (with-temp-file journal
            (insert "* Plan\n** timeblock\n"
                    "*** <" date " 17:30-18:00> Design\n"
                    "*** <" date " 17:45-18:45> Clean :pinned:\n"
                    "* Log\n** <" date " 19:00-20:00> unrelated\n"))
          (my/timeblock-publish)
          (with-temp-buffer
            (insert-file-contents my/timeblock-snapshot-file)
            (let* ((snapshot (json-parse-buffer))
                   (blocks (gethash "blocks" snapshot)))
              (should (equal (gethash "date" snapshot) date))
              (should (= (length blocks) 2))
              (should (eq (gethash "overlap" (aref blocks 0)) t))
              (should (eq (gethash "pinned" (aref blocks 1)) t)))))
      (delete-directory directory t))))

(provide 'dl-timeblock-test)
;;; dl-timeblock-test.el ends here
