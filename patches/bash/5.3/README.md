# bash 5.3 patches: how each one was qualified

These are the official GNU bash 5.3 patches `bash53-001` through `bash53-020`, applied with `patch -p0`.
After them `bash --version` reports 5.3.20.

## Why these are the right patches

- **Authoritative source.** They are the upstream maintainer's (Chet Ramey) numbered patch series for
  exactly the 5.3 release, from https://ftp.gnu.org/gnu/bash/bash-5.3-patches/. They are the fixes the bash project
  itself says belong on 5.3, in the order it says to apply them. Nothing here is a third-party backport.
- **Signed.** Each `bash53-NNN.patch` sits next to its upstream detached signature `bash53-NNN.patch.sig`.
  They were verified with `gpg --verify` against the key pinned in `artifacts.json` when they were added.
  Build time does not re-verify them (see the README in `patches/` for the idea of adding that).
- **Same set as before.** The patches used to be downloaded by `scripts/download_bash.sh` into `src/`.
  They were moved here unchanged so they are versioned with the repo and recorded in the SBOM. The only
  change is the file name (a `.patch` suffix) and the build script reading them from this directory.

## CVE status

None of the 20 patches names a CVE, and I found no published CVE against bash 5.3 (Debian security tracker,
stack.watch, CVEdetails) and a keyword search of NVD on 2026-12-09. That is a negative result from those
sources, not proof. Two ids that surfaced in an earlier web search, CVE-2026-53268 (netfilter `conntrack_irc`
out-of-bounds read) and CVE-2026-53221 (`ip6_vti` tunnel lookup), were read on NVD and are Linux kernel bugs, not
bash. They are not recorded here or in the SBOM.
Because there is no CVE, `patches.json` has no `cve` field: the patches appear in the SBOM as
`pedigree.patches` with type `defect` fix and there are **no VEX entries** for bash.

Several of the patches do fix memory-safety bugs (see 005, 009, 011, 015 below); they just were not assigned
CVE ids upstream.

## What each patch is for

Titles are the upstream summaries; `bug_url` in `patches.json` has the bug-bash list thread or Savannah bug.

| Patch | Fixes | Memory-safety? |
|---|---|---|
| 001 | `wait -n` with pid arguments in posix mode considers the wrong processes | no |
| 002 | `shm_open(2)` differences across systems | no |
| 003 | internal quoting left in nested array subscripts in arithmetic context | no |
| 004 | read error on `/sys/block/*/uevent` (kernel reports wrong size) | no |
| 005 | crash when restoring default signal disposition in a subshell | crash |
| 006 | wrong matches for non-ASCII ranges with `globasciiranges` | no |
| 007 | no-fork command substitution redirections affect the enclosing command | no |
| 008 | multibyte handling in `$'...'` backslash escapes | no |
| 009 | SIGINT during reverse i-search can use freed data | use-after-free |
| 010 | EXIT trap with `wait` can loop in a subshell | no |
| 011 | `mapfile` callback unsetting its array can reference freed memory | use-after-free |
| 012 | subshell can run an inherited EXIT trap on a fatal signal | no |
| 013 | comparing a pointer to the pre-`realloc` value (undefined behavior) | UB |
| 014 | removes a stray line that patch 011 introduced | no |
| 015 | `read` builtin can index its buffer at -1 | out-of-bounds |
| 016 | macOS dynamic pipe size | no (not Linux) |
| 017 | readline prompt redisplay with multibyte prompt | no |
| 018 | two readline redisplay problems | no |
| 019 | `isalpha` on bytes 128-255 on macOS | no (not Linux) |
| 020 | readline prompt wrapping after SIGWINCH | no |

016 and 019 target macOS behavior; they are harmless on Linux and are kept because the series is meant to be
applied whole. Skipping individual patches would make the build differ from what upstream tests.

## Adding a patch

Download `bash53-NNN` and `bash53-NNN.sig` from the GNU FTP directory, `gpg --verify`, copy the patch here as
`bash53-NNN.patch` (and the `.sig` as `.patch.sig`), then add an entry to `patches.json`.
If a CVE is later assigned to a bash patch, add a `cve` field and it becomes a VEX entry automatically.
