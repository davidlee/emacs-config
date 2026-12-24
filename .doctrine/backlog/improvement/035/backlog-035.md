# IMP-035: Use manual Emacs tabs while preserving project actions

<!-- Backlog item body — context, detail, links. The structured, queried fields
     live in the sister `backlog-NNN.toml`; this prose is free-form and is never
     structurally parsed (the storage rule). -->

## Intent

Use ordinary `tab-bar` tabs as manually arranged editing layouts. Keep
`project.el` as the source of buffer-local project discovery and preserve the
existing project command surface. Orrery's project-associated contexts can
provide desktop-level project navigation independently of Emacs tabs.

## Implementation sketch

- In `editing/dl-project.el`, disable both `otpp-override-mode` and
  `otpp-mode`. Keep OTPP installed and its configuration readily re-enableable
  during the experiment. Disabling override mode restores the usual
  `default-directory` scope for project, Consult and Magit commands.
- Make the existing `dl-project--save-tab-layout` advice on
  `tab-bar-select-tab` and `tab-bar-new-tab-to`, and its `kill-emacs-hook`
  registration, conditional on OTPP being enabled. Remove registrations
  when switching it off in a running Emacs. These depend on
  `otpp-get-tab-root-dir`; manually arranged tabs may contain several projects
  and have no meaningful single project root for automatic persistence.
- Retain `project-x-mode` for explicit save and restore of project layouts.
  Its `project-x-save-interval` should remain nil. Preserve existing saved
  states in `project-window-list`, the root-marker setup, and the existing
  protection against replacing unrestored layouts on the automatic path.
  Explicit `project-x-window-state-save` and `project-x-window-state-load`
  remain available under `C-x p w` and `C-x p j`; mirror these on the vacant
  `w` and `j` keys of the personal project map (`C-c p` / `SPC p`) for
  discoverability. Saving associates the selected tab's window arrangement
  with the current project's root, and can replace a previously saved layout.
  Restore is an explicit action in the selected tab.
  During verification, restoring a saved Dired buffer exposed an existing
  project-x bug: a trailing slash yields an empty buffer name. Normalize
  saved directory paths in the existing restore advice and cover it with
  an ERT regression test.
- Retain the file-map binding `C-c f f` / `SPC f f` and the
  `my/project-find-file-here` wrapper to keep rollback cheap. While OTPP is
  disabled its project-root override is redundant with ordinary project.el.
- Existing project commands (`C-c p` / `SPC p`), the project modeline,
  `project-vc-extra-root-markers` and zmx's project-switch-menu entry remain
  available. Use the existing `C-PgUp` / `C-PgDn` and native `C-x t` tab
  commands for manual layout navigation and management.

## Verification and rollback

- In a fresh Emacs and after re-evaluating the config in a running daemon,
  verify that OTPP no longer advises project commands or changes tabs.
- Create and rename two tabs, each containing buffers from different
  projects. `project-find-file`, project buffer switching, compile, grep,
  Dired, project switching and the zmx project action should use the
  ordinary buffer/project selection semantics without changing tabs.
- `project-kill-buffers` retains its normal project-wide scope; closing an
  editing tab is a separate manual action.
- Confirm manual tab switches and Emacs exit do not overwrite an existing
  project-x layout. Explicitly save and restore a scratch project layout.
- Run the Elisp parenthesis checks, existing project ERT tests and `just check`.
- Rollback is re-enabling both OTPP modes and their conditional layout-save
  registrations. Retain the package and persistence files throughout.

IMP-022 concerns OTPP-specific tab closure. Revisit its relevance once this
experiment establishes the desired tab semantics. A future Orrery control
buffer or frame-routing integration is a separate change.

## Implementation outcome (2026-12-23)

The `dl-project-use-otpp` switch defaults to nil. Re-evaluating the config in
the running daemon removed both OTPP modes and all three automatic
layout-save registrations. The project-map save and restore bindings and zmx
project menu entry were verified in the live daemon.

The three edited Elisp files pass parenthesis checks and lint. All eight
project ERT tests pass, including Dired layout restoration. An isolated
fresh-Emacs probe also exercised enabling then disabling OTPP, ordinary
project discovery with stale OTPP tab metadata, project switching within a
tab, explicit project-x save/restore and manual tab switches without writes.
The broad repository gate remains blocked by lint warnings in untouched
files; a separate full ERT run passed the project tests, with four unrelated
failures and one load error elsewhere. The change is live and uncommitted.
