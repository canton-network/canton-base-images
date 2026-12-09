# glibc 2.44 patches: how each one was qualified

`glibc-2.44.tar.xz` is the plain release. These patches are cherry-picks from the upstream stable branch
`release/2.44/master` at `https://sourceware.org/git/glibc.git`, taken by cloning it (`--filter=blob:none`) and
running `git format-patch` per commit. `patches.json` is the machine-readable record used for the SBOM.

## How a commit was selected

1. The upstream commit message names a `CVE-2026-*` id (every commit here has it in its subject or body).
   Commits on the branch that look security-relevant but have no CVE id were left out; they are listed at the
   bottom.
2. It is on the 2.44 stable branch, so the glibc project itself backported it to 2.44. Every patch
   carries the `(cherry picked from commit ...)` trailer pointing at the commit on master.
3. It applies cleanly in numeric order with `patch -p1` to the unmodified tarball.
4. glibc then builds (amd64 and arm64) and `ld.so` reports 2.44.

The CVE list itself came from a mix of sources (LFS ticket 6023 about post-2.44 fixes, Red Hat and Debian
trackers, aggregator sites), which I did not treat as authoritative. The authoritative link in every case is the
upstream commit message, so the CVE-to-commit mapping is whatever glibc says in its own history.

## Cross-check against Debian

Debian's glibc `2.44-3` ships one bulk `git-updates.diff` (a snapshot of the 2.44 stable branch from October 2026).
It contains the fixes for CVE-2026-18374 and CVE-2026-19499 but not the later ones, so it only confirms that
Debian follows the same upstream branch. It was not used as a patch source because it
is a single 258 KB diff with no per-CVE mapping.

## Patches

| Patch | CVE | Upstream commit on release/2.44 | What it fixes |
|---|---|---|---|
| 0001 | CVE-2026-19499 | `63b53df549` (master `b090cf226f`) | strfmon right-justification: `memmove` ignored that `__printf_buffer_pad` moved the pointers. Introduced in 2.37. |
| 0002 | CVE-2026-77117 | `6f9b2bfa50` | iconv SHIFT_JISX0213: pending character state not reset |
| 0003 | CVE-2026-80489 | `cb61572ea3` | iconv EUC_JISX0213: same class of bug as 0002 |
| 0004 | CVE-2026-18374 | `0b4e41fc51` | `fopen` heap overflow when parsing `ccs=` |
| 0005 | CVE-2026-8674 | `1f50262410` | resolver assertion failure when the search list is truncated |
| 0006 | CVE-2026-89092 | `c90398e005` | nscd `alloca` stack overflow in aicache/hstcache |
| 0007 | CVE-2026-97399 | `34106fee69` | PowerPC `strncasecmp` one-byte overread |
| 0008 | CVE-2026-84243 | `438677ef49` | path traversal through the `LANGUAGE` variable in intl |
| 0009 | CVE-2026-100290 | `fcfb867c58` | regex double free after an allocation failure |
| 0010 | CVE-2026-115819 | `063fdd4c7e` | wide `scanf` `%s`/`%[` writes a double null terminator |
| 0011 | CVE-2026-121757 | `a19add984c` | iconv UHC/CP949 advances the read pointer twice on a decode error |
| 0012 | CVE-2026-136270 | `360590d3b2` (**master**, fixed in 2.45) | `OUTPUT_CHARSET` not stripped for AT_SECURE programs (advisory GLIBC-SA-2026-0033) |

(The master hashes for the others are in each patch's `cherry picked from` trailer.)

### 0012 comes from master, not the 2.44 branch

Advisory GLIBC-SA-2026-0033 (public 2026-12-08, NVD record CVE-2026-136270) lists the fix commit `360590d3b2` for 2.45
only; it was not on `release/2.44/master` when added. The patch is the upstream commit as served by
`sourceware.org` (`commitdiff_plain`), unedited, two files: `intl/dcigettext.c` and `sysdeps/generic/unsecvars.h`.
It applies cleanly after 0001-0011. The bug only matters for setuid/setgid programs; none were found in how these
images are built, so exposure is probably low. When upstream cherry-picks it to `release/2.44/master` and the
version is bumped, drop this patch if the release contains it.

## Edits made while extracting

- `NEWS` hunks were removed so the patches apply to the release tarball.
- Patches 0001, 0005, 0007, 0008, 0009 and 0010 also include upstream's regression test files/Makefile hunks; 0002, 0003, 0004, 0006 and 0011 are source-only.
- 0011 is `iconvdata/uhc.c` only. Its test and `iconvdata/Makefile` hunks depend on commits that were not
  taken, and a first attempt applied partially and left the tree broken, so the file was regenerated with only the
  source change.

## SBOM state

- 0001-0006, 0008-0012 are `resolved_with_pedigree`.
- 0007 (PowerPC only) is `not_affected` with justification `code_not_present`, via the `not_affected` key in
  `patches.json`, because the images are amd64 and arm64. The patch is still applied (it is a no-op on those
  architectures).

## Verified, and what was not

- All 11 apply in order; glibc builds for amd64 and arm64.
- A runtime test of 0004: against the patched libc, `fopen(..., "w,ccs=")` and `"w,ccs=,"` fail with EINVAL
  and `"w,ccs=UTF-8"` still opens.
- The glibc test suite was not run, and the other ten fixes were not exercised at runtime.

## Known gaps

Not in the 2.44 branch when checked, so affected and unpatched here: CVE-2026-86805 and CVE-2026-95818 (dynamic
loader). Debian lists fixes for the first two on the 2.43
branch only.

Security-looking branch commits with no CVE id yet, not included: glob double free `809fd7179d`,
IBM1390/IBM1399 `18d998ebe1`, ISO-2022-CN-EXT `625054f30f`, tdelete OOB write `d6ff274313`,
`_dl_exception_create_format` `d64d0b800d`, powerpc loader messages `d3528b8e93`, `$ORIGIN` in AT_SECURE
`6b48c0b29c`, fts overflows `534e36bbf7` and `d1e132966e`.
