;;; init.el --- Emacs init -*- lexical-binding: t; -*-
(setopt debug-on-event 'sigusr2)
(setopt auth-sources '("secrets:Login"))

;; One section per config directory (`dl-dirs-config', core/dl-dirs.el).

;; core/
(require 'dl-compile)
(require 'dl-core)
(require 'dl-notes-paths)
(require 'dl-backup)
(require 'dl-policy-lint)
(require 'dl-help)
(require 'dl-secret)
(require 'dl-buffer-management)
(require 'dl-window)

;; ui/
(require 'dl-theme)
(require 'dl-faces)
(require 'dl-interface)
(require 'dl-popups)
(require 'dl-modeline)

;; keys/ (dl-keybind loads last, below)
(require 'dl-keymap)
(require 'dl-meow-map)
(require 'dl-meow)

;; desktop/
(require 'dl-sleipnir-doctor)
;;(require 'dl-umbriel)
(require 'orrery nil t)
(require 'dl-emskin)
(require 'dl-foxmacs)

;; dev/
(require 'dl-eglot)
(require 'dl-diagnostics)
(require 'dl-treesit)
(require 'dl-delimiters)
(require 'dl-test)

;; completion/ (VOMPECCC)
(require 'dl-completion) ; vanilla emacs completion
(require 'dl-vertico)    ; better minibuffer UI
(require 'dl-orderless)  ; fuzzy / flexible matching
(require 'dl-marginalia) ; completion metadata
(require 'dl-prescient)  ; frequency sorting
(require 'dl-embark)     ; actions on search results
(require 'dl-consult)    ; Search/navigation commands
(require 'dl-consult-notes) ; per-class notes sources
(require 'dl-corfu)      ; in-buffer completions

;; editing/
(require 'dl-persist)
(require 'dl-session)
(require 'dl-prose)
(require 'dl-format)
(require 'dl-multi-edit)
(require 'dl-project)
(require 'dl-snippets)
(require 'dl-motion)
(require 'dl-search)
(require 'dl-dwim)
(require 'dl-comment)
(require 'dl-select)
(require 'dl-iedit)
(require 'dl-diagram)
(require 'dl-indent)
(require 'dl-fold)
(require 'dl-crux)
(require 'dl-move-text)
(require 'dl-file-ops)

;; org/
(require 'dl-org)
(require 'dl-org-capture)
(require 'dl-org-agenda)
(require 'dl-denote)
(require 'dl-denote-templates)
(require 'dl-denote-blog)
(require 'dl-denote-journal)
(require 'dl-timeblock)
(require 'dl-denote-promote)
(require 'dl-org-ql)
(require 'dl-review)
(require 'dl-org-roam)
(require 'dl-org-gcal)
(require 'dl-org-iw)

;; lang/
(require 'dl-elisp)
(require 'dl-insert-elisp-header)
(require 'dl-markdown)
(require 'dl-lang-common)
(require 'dl-nix)
(require 'dl-typst)
(require 'dl-nushell)
(require 'dl-zig)
(require 'dl-janet)
(require 'dl-common-lisp)

;; term/
(require 'dl-term)
(require 'dl-ghostel)
(require 'dl-zmx)
(require 'dl-zmx-status)
(when (executable-find dl-zmx-command) (dl-zmx-status-mode))
(with-eval-after-load 'ol (require 'dl-zmx-org)) ;; LLMS be fucking up my pretty

;; ai/
(require 'dl-satan)
(require 'dl-claude)
(require 'dl-agent-shell)
(require 'dl-agent-review)
(require 'dl-llm-gateway)
(require 'dl-gptel)
(require 'dl-minuet)
(require 'dl-eca)
(require 'dl-sediment)

;; comms/
(require 'dl-gnus)
(require 'dl-erc)
(require 'dl-elpher)
(require 'dl-nostr)

;; apps/
(require 'dl-magit)
(require 'dl-ediff)
(require 'dl-excali)
(require 'dl-smudge)
(require 'dl-dired)
(require 'dl-dirvish)

;; keys/: last, so its chords win over package bindings.
(require 'dl-keybind)

;;; init.el ends here
