;;; dl-timeblock.el --- Journal time blocks -*- lexical-binding: t; -*-

(require 'cl-lib)
(require 'json)
(require 'org)
(require 'org-element)
(require 'seq)
(require 'dl-denote-journal)

(defvar my/timeblock-snapshot-file
  (expand-file-name "emacs/timeblocks.json"
                    (or (getenv "XDG_CACHE_HOME") "~/.cache"))
  "Read-only desktop snapshot of the saved personal journal's time blocks.")

(defvar my/timeblock--published-date nil)
(defvar my/timeblock--timer nil)

(defun my/timeblock--today-file ()
  (my/journal--today-file dl-notes-journal-dir "journal"))

(defun my/timeblock--date ()
  "Return the date of the current personal daily journal."
  (unless (equal (my/journal--buffer-realm) '(personal daily))
    (user-error "Open a personal daily journal"))
  (let* ((parsed (my/journal--parse-basename
                  (file-name-nondirectory buffer-file-name)))
         (slug (nth 1 parsed)))
    (unless (and slug (string-match "\\`[0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}" slug))
      (user-error "Cannot determine the journal date"))
    (match-string 0 slug)))

(defun my/timeblock--child (parent title)
  (seq-find (lambda (element)
              (and (eq (org-element-type element) 'headline)
                   (string-equal-ignore-case
                    (org-element-property :raw-value element) title)))
            (org-element-contents parent)))

(defun my/timeblock--section (tree)
  (when-let* ((plan (my/timeblock--child tree "Plan")))
    (my/timeblock--child plan "timeblock")))

(defun my/timeblock--minutes (text)
  "Parse a positive duration such as 30m, 2h, or 1h30m."
  (unless (string-match "\\`\\(?:\\([0-9]+\\)h\\)?\\(?:\\([0-9]+\\)m?\\)?\\'" text)
    (user-error "Use a duration such as 30m, 2h or 1h30m"))
  (let ((minutes (+ (* 60 (string-to-number (or (match-string 1 text) "0")))
                    (string-to-number (or (match-string 2 text) "0")))))
    (unless (> minutes 0)
      (user-error "Duration must be positive"))
    minutes))

(defun my/timeblock--clock (text)
  "Parse HH:MM into minutes since midnight."
  (unless (string-match "\\`\\([0-9]\\{2\\}\\):\\([0-9]\\{2\\}\\)\\'" text)
    (user-error "Use HH:MM"))
  (let ((hour (string-to-number (match-string 1 text)))
        (minute (string-to-number (match-string 2 text))))
    (unless (and (< hour 24) (< minute 60))
      (user-error "Invalid clock time: %s" text))
    (+ (* hour 60) minute)))

(defun my/timeblock--format-clock (minutes)
  (format "%02d:%02d" (/ minutes 60) (% minutes 60)))

(defun my/timeblock--range (date start end)
  (unless (and (<= 0 start) (< start end 1440))
    (user-error "Time blocks must have a positive duration within the journal day"))
  (format "<%s %s-%s>" date
          (my/timeblock--format-clock start)
          (my/timeblock--format-clock end)))

(defun my/timeblock--parse-block (heading date)
  "Read a direct child HEADING of the timeblock section."
  (let* ((title (org-element-property :raw-value heading))
         (ts (car (org-element-property :title heading)))
         (raw (and (eq (org-element-type ts) 'timestamp)
                   (org-element-property :raw-value ts))))
    (unless (and raw
                 (string-prefix-p raw title)
                 (string-prefix-p (concat "<" date " ") raw)
                 (not (string-match-p "--" raw))
                 (eq (org-element-property :type ts) 'active-range)
                 (org-element-property :hour-start ts)
                 (org-element-property :hour-end ts))
      (user-error "Invalid timeblock heading: %s" title))
    (let* ((start (+ (* 60 (org-element-property :hour-start ts))
                     (org-element-property :minute-start ts)))
           (end (+ (* 60 (org-element-property :hour-end ts))
                   (org-element-property :minute-end ts)))
           (name (string-trim (substring title (length raw)))))
      (unless (and (< start end 1440) (not (string-empty-p name)))
        (user-error "Invalid timeblock range or title: %s" title))
      (list :heading (org-element-property :begin heading)
            :timestamp (org-element-property :begin ts)
            :raw raw :start start :end end :title name
            :pinned (and (member "pinned" (org-element-property :tags heading)) t)))))

(defun my/timeblock--blocks (section date)
  (mapcar (lambda (heading) (my/timeblock--parse-block heading date))
          (seq-filter (lambda (element)
                        (eq (org-element-type element) 'headline))
                      (org-element-contents section))))

(defun my/timeblock--read-blocks (&optional date)
  (org-with-wide-buffer
   (when-let* ((section (my/timeblock--section (org-element-parse-buffer))))
     (my/timeblock--blocks section (or date (my/timeblock--date))))))

(defun my/timeblock--overlap-p (block blocks)
  (seq-some (lambda (other)
              (and (not (eq other block))
                   (< (plist-get block :start) (plist-get other :end))
                   (< (plist-get other :start) (plist-get block :end))))
            blocks))

(defun my/timeblock-check ()
  "Report overlapping blocks in this journal."
  (interactive)
  (let* ((blocks (my/timeblock--read-blocks))
         (overlaps (seq-filter (lambda (block)
                                 (my/timeblock--overlap-p block blocks))
                               blocks)))
    (if overlaps
        (message "Overlapping timeblocks: %s"
                 (mapconcat (lambda (block) (plist-get block :title)) overlaps "; "))
      (message "No overlapping timeblocks"))))

(defun my/timeblock--round-now ()
  (let* ((now (decode-time))
         (minutes (+ (* 60 (decoded-time-hour now))
                     (decoded-time-minute now)))
         (fraction (if (zerop (decoded-time-second now)) 0 1)))
    (* 5 (/ (+ minutes fraction 4) 5))))

(defun my/timeblock--input (input)
  (setq input (string-trim input))
  (unless (string-match
           "\\`\\(?:\\([0-9][0-9]:[0-9][0-9]\\) +\\)?\\([^[:space:]]+\\) +\\(.+\\)\\'"
           input)
    (user-error "Use [HH:MM] DURATION TITLE"))
  (let ((clock (match-string 1 input))
        (duration (match-string 2 input))
        (title (match-string 3 input)))
    (list (and clock (my/timeblock--clock clock))
          (my/timeblock--minutes duration) title)))

(defun my/timeblock--insert (start duration title)
  "Insert a block into the current journal buffer."
  (org-with-wide-buffer
   (let* ((date (my/timeblock--date))
          (tree (org-element-parse-buffer))
          (plan (my/timeblock--child tree "Plan"))
          (section (my/timeblock--section tree))
          (blocks (and section (my/timeblock--blocks section date)))
          (start (or start (plist-get (car (last blocks)) :end)
                     (my/timeblock--round-now)))
          (range (my/timeblock--range date start (+ start duration))))
     (atomic-change-group
       (goto-char (cond (section (org-element-property :end section))
                        (plan (org-element-property :end plan))
                        (t (point-max))))
       (unless (bolp) (insert "\n"))
       (unless plan (insert "* Plan\n"))
       (unless section (insert "** timeblock\n\n"))
       (insert "*** " range " " title "\n")
       (forward-line -1)
       (org-fold-show-context))
     (point))))

(defun my/timeblock-add (input)
  "Append a timeblock to today's personal journal."
  (interactive "sTimeblock ([HH:MM] duration title): ")
  (pcase-let ((`(,start ,duration ,title) (my/timeblock--input input)))
    (my/journal-note)
    (goto-char (my/timeblock--insert start duration title))
    (my/timeblock-check)))

(defun my/timeblock--at-point ()
  (org-with-wide-buffer
   (save-excursion
     (org-back-to-heading t)
     (or (seq-find (lambda (block) (= (point) (plist-get block :heading)))
                   (my/timeblock--read-blocks))
         (user-error "Point must be in a timeblock heading or its body")))))

(defun my/timeblock--replace-range (block start end)
  (let ((range (my/timeblock--range (my/timeblock--date) start end))
        (position (plist-get block :timestamp)))
    (org-with-wide-buffer
     (save-excursion
       (goto-char position)
       (atomic-change-group
         (delete-region position (+ position (length (plist-get block :raw))))
         (insert range)))))
  (my/timeblock-check))

(defun my/timeblock-resize (duration)
  "Set the duration of the block at point."
  (interactive "sDuration: ")
  (let* ((block (my/timeblock--at-point))
         (start (plist-get block :start)))
    (my/timeblock--replace-range block start (+ start (my/timeblock--minutes duration)))))

(defun my/timeblock-move (clock)
  "Move the block at point to CLOCK, preserving its duration."
  (interactive "sNew start (HH:MM): ")
  (let* ((block (my/timeblock--at-point))
         (start (my/timeblock--clock clock))
         (duration (- (plist-get block :end) (plist-get block :start))))
    (my/timeblock--replace-range block start (+ start duration))))

(defun my/timeblock-toggle-pinned ()
  "Toggle the local pinned tag on the block at point."
  (interactive)
  (let ((block (my/timeblock--at-point)))
    (org-with-wide-buffer
     (save-excursion
       (goto-char (plist-get block :heading))
       (org-toggle-tag "pinned" (if (plist-get block :pinned) 'off 'on))))))

(defun my/timeblock--snapshot (date blocks)
  (json-serialize
   (list :date date
         :blocks (vconcat
                  (mapcar (lambda (block)
                            (list :title (plist-get block :title)
                                  :start (my/timeblock--format-clock (plist-get block :start))
                                  :end (my/timeblock--format-clock (plist-get block :end))
                                  :pinned (or (plist-get block :pinned) :false)
                                  :overlap (if (my/timeblock--overlap-p block blocks) t :false)))
                          blocks)))))

(defun my/timeblock-publish ()
  "Atomically publish today's saved journal blocks as JSON."
  (interactive)
  (let* ((file (my/timeblock--today-file))
         (date (format-time-string "%Y-%m-%d"))
         (blocks (when (file-readable-p file)
                   (with-temp-buffer
                     (insert-file-contents file)
                     (let ((org-inhibit-startup t))
                       (delay-mode-hooks (org-mode)))
                     (my/timeblock--read-blocks date))))
         (directory (file-name-directory my/timeblock-snapshot-file)))
    (make-directory directory t)
    (let ((temporary (make-temp-file (expand-file-name ".timeblocks-" directory))))
      (unwind-protect
          (progn
            (write-region (concat (my/timeblock--snapshot date blocks) "\n")
                          nil temporary nil 'silent)
            (rename-file temporary my/timeblock-snapshot-file t)
            (setq my/timeblock--published-date date))
        (when (file-exists-p temporary) (delete-file temporary))))))

(defun my/timeblock--publish-safely ()
  (condition-case err
      (my/timeblock-publish)
    (error (message "Timeblock snapshot: %s" (error-message-string err)))))

(defun my/timeblock--after-save ()
  (when (equal buffer-file-name (my/timeblock--today-file))
    (my/timeblock--publish-safely)))

(defun my/timeblock--publish-on-date-change ()
  (unless (equal my/timeblock--published-date (format-time-string "%Y-%m-%d"))
    (my/timeblock--publish-safely)))

(add-hook 'after-save-hook #'my/timeblock--after-save)
(unless noninteractive
  (unless (timerp my/timeblock--timer)
    (setq my/timeblock--timer
          (run-with-timer 0 60 #'my/timeblock--publish-on-date-change))))

(provide 'dl-timeblock)
;;; dl-timeblock.el ends here
