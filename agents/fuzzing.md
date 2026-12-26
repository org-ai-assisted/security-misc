<!--
Copyright (C) 2026 - 2026 ENCRYPTED SUPPORT LLC <adrelanos@whonix.org>
See the file COPYING for copying conditions.

AI-Assisted
-->

# Fuzzing

Fuzz suites live in
[org-ai-assisted/dist-ai](https://github.com/org-ai-assisted/dist-ai), not in-tree
(standing rule: dm packages keep only basic tests). Each resolves this checkout via
`SECURITY_MISC_REPO`.

## Hypothesis property fuzz

- Suite: `security-misc-tests-fuzz` (`usr/share/security-misc-tests-fuzz/test_property.py`).
- Run from THIS checkout: `SECURITY_MISC_REPO="$PWD" <dist-ai-checkout>/usr/bin/security-misc-tests-fuzz`
  (`SECURITY_MISC_REPO` must point at security-misc, not dist-ai).
- Target: `fm_shim_frontend.get_path_list_from_uris`, the URI-validation chokepoint
  between the FileManager1 D-Bus surface and the user-facing dialog. Properties:
  `never_raises`, output paths absolute, no dangerous chars (newline/NUL),
  unique-and-sorted, idempotent, plus a fixed adversarial-input regression set.
- At introduction this found an exploitable bug: a URI with a single path component
  longer than `NAME_MAX` (255 bytes) crashed the process via an uncaught
  `OSError(ENAMETOOLONG)` from `Path.exists()`; fixed in the same commit that added it.

## dfuzzer (D-Bus)

- Suite: `security-misc-tests-fuzz-dbus`
  (`usr/share/security-misc-tests-fuzz-dbus/{dfuzzer-build.sh,dfuzzer-run.sh}`).
- Process-level fuzzing of fm-shim-backend's `org.freedesktop.FileManager1` surface:
  builds dfuzzer from the pinned upstream tag, compiles the real backend, boots it under
  a transient `dbus-run-session`, and walks every method/signal with adversarial payloads.
- Heavier than the in-process property fuzz (needs the session bus + a from-source build),
  so it runs in the OVH sandbox full run, not the core PR lane.

## ClusterFuzzLite (Atheris / libFuzzer)

Not yet wired up. Mirror helper-scripts'
`.clusterfuzzlite/{Dockerfile,build.sh,project.yaml}` + `fuzz/fuzz_<pkg>.py` setup as a
dist-ai suite when the property-fuzz layer has caught the easy wins and the harder,
coverage-guided layer is justified.

## Trust footprint

- Hypothesis, pytest, PyQt5 + sip: Debian apt.
- dfuzzer: pinned upstream tag + exact commit (verified in `dfuzzer-build.sh`), built
  from source (not Debian-packaged).
- ClusterFuzzLite + Atheris (when added): Google; per-pin provenance in the future
  `.clusterfuzzlite/Dockerfile`.
