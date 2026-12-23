# IMP-034: Low-friction journal time blocking

<!-- Backlog item body — context, detail, links. The structured, queried fields
     live in the sister `backlog-NNN.toml`; this prose is free-form and is never
     structurally parsed (the storage rule). -->

## Sketch

Use active Org time ranges under today's personal journal's `* Plan` /
`** timeblock`. Create the subtree on first capture. Preserve the existing
org-timeblock view and agenda integration.

- Capture with one prompt: `30m Design`, `2h Chores`, or
  `17:30 30m Design`. The first default start rounds up to a five-minute
  boundary. Later captures default to the final block's end.
- Move or resize the block at point. Use an ordinary local `:pinned:` tag
  to mark fixed commitments. Check overlaps in the journal's timeblock subtree.
- Publish a dated JSON snapshot of saved personal-journal blocks for a
  desktop consumer. The consumer can compute current and next blocks locally.
- Keep changes to a small Org module and the notes command map.

Keep automatic reflow, external calendar integration and desktop writes as
follow-up work. Reflow will need to account for pinned slots and intentional
gaps. Future desktop writes should invoke the editor's editing operations.

Verify capture and edits against representative journal fixtures, including
duration shorthand, existing subtrees, pinned tags, overlap boundaries, and
JSON export.

## Initial implementation

Implemented in `org/dl-timeblock.el` with `C-c n t` / `SPC n t` for
capture, commands for editing and overlap checks, and an atomic saved-journal
snapshot at `$XDG_CACHE_HOME/emacs/timeblocks.json` (defaulting to
`~/.cache/emacs/timeblocks.json`). Blocks are same-day time ranges. The
snapshot includes pinned and overlap flags and refreshes on save and date
rollover.

Three focused ERT tests and lint of the changed Elisp files passed. The
full `just check` gate stops at unrelated existing lint warnings. Live
loading and snapshot publication were verified.
