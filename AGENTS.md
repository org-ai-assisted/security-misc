# Agent Guidelines for security-misc

## General Guidelines

- Check `./agents/` for component-specific notes before reviewing or commenting.
- Upstream repository: Kicksecure/security-misc
- No need to mention accepted/fixed/done things unless there is a specific
  reason why it is needed in memory.

## Component Notes

- [fm-shim](./agents/fm-shim.md) - FileManager1 D-Bus shim (backend + frontend)
- [fuzzing](./agents/fuzzing.md) - Hypothesis property fuzz + dfuzzer D-Bus fuzz,
  in dist-ai (see "dist-ai test suites" below); ClusterFuzzLite not yet wired up.

## dist-ai test suites

Comprehensive / regression / fuzz / e2e suites live in
[org-ai-assisted/dist-ai](https://github.com/org-ai-assisted/dist-ai), not in-tree
(standing rule). Each resolves this checkout via `SECURITY_MISC_REPO`, which must
point at security-misc (NOT dist-ai); from THIS checkout run
`SECURITY_MISC_REPO="$PWD" <dist-ai-checkout>/usr/bin/<runner>`. Suites:

- `security-misc-tests` (`usr/share/security-misc-tests/`) - ssh-audit config, PAM,
  mount-unit, hardening-flags, namespace-propagation (pytest). The userns-marked
  tests here (namespace propagation, remount-secure --check no-write) run only on
  the bare-runner userns lane (`pytest -m userns`); the hardened container cannot
  provide unprivileged user namespaces.
- `security-misc-tests-remount` - remount-secure option/level parsing,
  --runtime-dir-uid, drop-in function override (host-safe shell).
- `security-misc-tests-emerg` - emerg-shutdown panic-state C unit + CBMC proofs/canaries.
- `security-misc-tests-codeql-prep` - regression for this repo's `ci/codeql-prepare.sh`.
- `security-misc-tests-fuzz` - Hypothesis property fuzz of fm_shim_frontend
  `get_path_list_from_uris`.
- `security-misc-tests-fuzz-dbus` - dfuzzer fuzz of fm-shim-backend's FileManager1 D-Bus
  surface.
- `security-misc-tests-root` - real-root tests: permission-hardener config parsing,
  what a non-root account can still execute after remount-secure, emerg-shutdown keyboard hotplug (runs in the OVH sandbox and the reusable
  workflow's bare-runner root lane).
- `security-misc-tests-e2e` - hard-gating scan of the production SSH servers; each
  disabled kernel module name exists in the Debian kernel, no Wi-Fi module is disabled.
  A name without a module needs an entry in `NO_MODULE` of `test_modprobe_names_exist.py`.

## pkg-config quoting in build script

`pkg-config` output is designed to be word-split by shells. Quoting it via bash
arrays just reimplements word splitting manually. The unquoted
`$(pkg-config ...)` is intentional. Upstream has a NOTE comment explaining this.
Do not re-propose this change.

## Accepted Threat Model

- systemd user manager environment is trusted.
- Python >= 3.13.5 required.
