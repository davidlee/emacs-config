# ISS-026: just lint installs :vc packages into elpa/ as a compile side effect

<!-- Backlog item body — context, detail, links. The structured, queried fields
     live in the sister `backlog-NNN.toml`; this prose is free-form and is never
     structurally parsed (the storage rule). -->

## Problem

When `use-package` is byte-compiled, a `:vc` stanza installs its package at
compile time (`use-package-handler/:vc`). `just lint` byte-compiles every
config file, so it clones any missing `:vc` package into the live `elpa/`.
Packages show up there without anyone choosing to install them.

## Observed

Adding `lang/dl-janet.el` without `:rev` made `just lint` install all four
Janet packages at their `:last-release` revision (stale: upstream never bumps
`Version:`). The live config then loaded those clones. `janet-ts-mode` had no
`auto-mode-alist` autoload, so `.janet` files opened in `fundamental-mode`.
The cause was invisible until someone noticed the missing highlighting.

## Options

- Bind `use-package-vc-install` (or `package-vc-install`) to a no-op in the
  lint compile child (`bin/elisp-compile-child`). Compilation needs the
  macro expansion, not the install.
- Or make the lint child use a throwaway `package-user-dir`.

Tests already avoid this: `test/dl-janet-test.el` loads `.el` sources and
stubs `use-package-vc-install`.
