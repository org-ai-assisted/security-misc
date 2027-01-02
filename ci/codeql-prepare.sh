#!/bin/bash

## Copyright (C) 2026 - 2026 ENCRYPTED SUPPORT LLC <adrelanos@whonix.org>
## See the file COPYING for copying conditions.

## AI-Assisted

## CodeQL pre-init source-tree prep.
##
## This repo names installable files with a '#<package-tag>' suffix
## (Kicksecure/genmkfile convention - the suffix routes the file to
## the correct Debian binary package at build time). The suffix
## breaks two CodeQL paths:
##
##   * Python extractor discovers source files by the '.py'
##     extension; 'foo.py#security-misc-shared' is invisible.
##   * gcc selects driver behavior by extension; 'foo.c#tag' is
##     treated by ld as a linker script ("file format not
##     recognized"). The compile helpers used by ci/codeql-build.sh
##     receive their .c source by path argument, so a clean
##     '.c'-extension symlink is required here too.
##
## Walk the tracked file list and create same-directory symlinks and copies
## without the '#tag' suffix so both extractors and gcc see the source under
## its conventional name. Symlinks point at the original tagged file via
## basename so the link resolves regardless of how the tree is later moved.

set -o errexit
set -o nounset
set -o pipefail
set -o errtrace
shopt -s inherit_errexit
shopt -s shift_verbose
export LC_ALL=C

repo_root="$(git rev-parse --show-toplevel)"
cd -- "${repo_root}"

linked=0
copied=0
skipped=0

## Create the clean-named artifact for one tagged source. Idempotent:
## safe to re-run on a dirty tree (ln -snf / cp --remove-destination both
## replace a prior-run artifact), so a changed tagged source is always
## re-propagated.
make_clean() {
  local tagged="$1"
  local clean="$2"
  local target

  ## A tracked source that is ITSELF a symlink is pathological: no security-misc
  ## source is a symlink, and either artifact kind would just follow it OUT of the
  ## repo -- CodeQL dereferences the clean symlink, and cp of a symlinked source
  ## could hang on a device node. Fail closed rather than silently scan a file
  ## outside the tree (bogus results). This is not an exfiltration control: a
  ## trusted committer already holds any secret, and a fork-PR CI run has none and
  ## sees only repo content the committer controls -- so following a symlink gains
  ## no capability. Refusing it keeps the scan honest and the handling uniform.
  if [ -L "${tagged}" ]; then
    printf '%s\n' "${0##*/}: ERROR: tracked source is a symlink, refusing: '${tagged}'" >&2
    exit 1
  fi

  ## Symlink target is relative to the link's directory.
  target="$(basename -- "${tagged}")"

  ## A HEADER needs a real '.h' copy, never a symlink: CodeQL
  ## canonicalizes a symlinked #include target to the tagged realpath,
  ## whose extension is '.h#<tag>' (not a header), so
  ## cpp/include-non-header flags every repo-local header include. A
  ## real '.h' copy has a genuine header extension. '.c'/'.py' are
  ## compiled/extracted by path (never an #include target), so a symlink
  ## to the real tagged file is enough. Decide by the CLEAN name's real
  ## extension - a '.h#' can appear mid-path, so match the suffix, not a substring.
  case "${clean}" in
    *.h)
      cp --remove-destination -- "${tagged}" "${clean}"
      copied=$((copied + 1))
      ;;
    *)
      ln --symbolic --no-dereference --force -- "${target}" "${clean}"
      linked=$((linked + 1))
      ;;
  esac
}

while IFS= read -r tagged; do
  ## Only files where the suffix immediately follows a known
  ## source-language extension. Other tagged files (config files,
  ## scripts without an extension, etc.) need no rename.
  case "${tagged}" in
    *'.py#'*|*'.c#'*|*'.h#'*)
      ;;
    *)
      continue
      ;;
  esac

  clean="${tagged%#*}"

  ## Protect a genuinely TRACKED file at the clean path (a real
  ## untagged source we must not clobber). A prior-run artifact is
  ## untracked and gets refreshed, keeping the script idempotent.
  if git ls-files --error-unmatch -- "${clean}" >/dev/null 2>&1; then
    skipped=$((skipped + 1))
    continue
  fi

  make_clean "${tagged}" "${clean}"
done < <(git ls-files -- '*.py#*' '*.c#*' '*.h#*')

printf '%s\n' \
  "codeql-prepare: linked=${linked} copied=${copied} skipped=${skipped}"
