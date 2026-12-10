# Patches

Layout: `patches/<application>/<version>/NNNN-description-CVE-ID.patch`, plus `patches.json` and `README.md` in the
same directory. Currently wired up for busybox, bash and glibc.

## How it works

- **Build:** right after extracting the source, `scripts/build_busybox.sh`, `build_bash.sh` and `build_glibc.sh`
  apply every `*.patch` in `patches/<app>/<version>/` in name order (busybox and glibc `-p1`, bash `-p0`) through
  the shared `apply_patches` in `scripts/lib_patches.sh`. The version comes from `artifacts.json`. A version with no directory is built unpatched, so after a version bump
  the old directory is silently ignored: review it, drop patches the new release already contains, and create a
  new `<version>/` directory for those still needed. Already-extracted build trees are not re-patched; use `--clean`.
- **Strict apply:** `patch` runs with `--force --fuzz=0 --no-backup-if-mismatch`: no prompts, context must match
  exactly (offsets are fine), and a patch that already looks applied fails instead of being silently reversed.
- **If a patch fails:** the build stops. The half-patched tree is kept as `<tree>.patch-failed` (glibc:
  `build/glibc.patch-failed`, bash: `build/bash.patch-failed`, busybox: `build/busybox_<variant>_build.patch-failed`)
  with its `*.rej` files, and the full patch output is in `build/logs/<app>_patch.log`. The original tree path is gone,
  so the next run extracts and patches again from scratch rather than building a half-patched tree. `--clean`
  deletes the `.patch-failed` trees. `.orig` backups are not kept; re-extract the tarball to compare.
- **SBOM:** `scripts/create_rootfs.sh` (`add_patch_vex`) reads `patches.json` and writes to `/etc/sbom.cdx.json`:

| `patches.json` field | Where it ends up |
|---|---|
| every entry | `components[].pedigree.patches[]`; `type` from `type` (default: `cherry-pick` for an `upstream` patch with a CVE, otherwise `backport`); `diff.url` from `patch_url` or `url` |
| `cve`, `also_fixes` | one `resolves[]` issue per CVE (`references` from `references`), and one `vulnerabilities[]` VEX entry per CVE |
| no `cve` | pedigree only, as a `defect` fix using `id` and `bug_url`; no VEX entry |
| `config` (busybox) | VEX state is `resolved_with_pedigree` if that `CONFIG_*` is `=y` in the variant's config, else `not_affected` / `code_not_present` |
| `not_affected` | forces `not_affected` with the given justification and detail (e.g. code of another architecture) |
| `url`, `patch_url`, `references`, `bug_url` | `vulnerabilities[].advisories` (fix link first) |
| `source_note` | the VEX `analysis.detail` text |

## Adding a patch

1. **Find and choose the fix.** Do not rely on a CVE id appearing in a commit message: some upstream fixes have
   none. Cross-check the project's advisories or distro trackers and match the advisory's fix commit to the
   commit on your release branch (glibc: `advisories/GLIBC-SA-*` on master and the `(cherry picked from commit ...)`
   trailers). If a commit is matched only by description, say so in the README. If the fix is not yet on the
   release branch and comes from master, say so too.
2. **Prepare the file** as `NNNN-description-CVE-ID.patch` (next number in order), in the patch level the build
   script uses for that application. Drop `NEWS`/ChangeLog hunks and any test or Makefile hunks that depend on
   commits you are not taking, and say so in the README. Verify it applies in order to the unmodified tarball.
   For a new application or version, copy `patches/_template/` first.
3. **Add an entry to `patches.json`.** Required: `file`, `title`, `description`, `origin`, `url`; `id` when there is
   no `cve`. Optional: `cve`, `also_fixes`, `config` (busybox), `not_affected`, `type`, `patch_url`, `references`,
   `source_note`, `bug_url`. See `_template/patches.json`. Set `type` when the default is wrong. CycloneDX meanings:
   `cherry-pick` = a commit taken from another branch of the same software; `backport` = code from a newer
   version applied to an older one; `unofficial` = not written by the software's maintainers (e.g. a
   contributor's list post with no maintainer commit); `monkey` = changes runtime behavior.
4. **Write down how it was qualified** in that directory's `README.md` (template: `_template/README.md`): where
   the text came from, how it was matched to the CVE, edits made, what was built and tested. Add a row to its
   provenance table and a row to the table for the version below.
5. **Run `./scripts/validate_patches.sh`.** It checks that every patch has an entry and vice versa, that required
   fields and a valid `type` are present, that patches without a CVE have an `id`, and that the README mentions each CVE.
6. **Rebuild with `--clean`** and confirm the patch applies and the component compiles, then rebuild an image and
   check `/etc/sbom.cdx.json` (`jq '.components[]|select(."bom-ref"=="<app>")|.pedigree.patches' ...`).

A new application (not busybox, bash or glibc) also needs an apply step in its `build_*.sh` (copy the loop in
`build_glibc.sh`) and a call `add_patch_vex "${rootfs_dir}" "<bom-ref>" "${WORK_DIR}/patches/<app>/<version>/patches.json"`
at the end of its `install_*` function in `create_rootfs.sh`.

## busybox/1.38.0

| Patch | CVE | Source |
|---|---|---|
| 0001-tftpd | CVE-2026-136411 | upstream `b67f7b7d14ac` |
| 0002-ash-ifsbreakup | CVE-2026-38754 | upstream `a448b6d5` |
| 0003-ash-evalfun | CVE-2026-38755 | Debian 1:1.38.0-3 (busybox list, June 2026) |
| 0004-awk-awk_sub | CVE-2026-38753 | Debian 1:1.38.0-3 |
| 0005-awk-evaluate | CVE-2026-38752 | Debian 1:1.38.0-3 |

## bash/5.3

Official GNU bash 5.3 patches `bash53-001` to `-020` (bash reports 5.3.20), saved as
`bash53-NNN.patch` with the upstream GPG signature `bash53-NNN.patch.sig` (key in
`artifacts.json`). They were signature-verified when added. None carries a CVE id, so they
appear in the SBOM pedigree as `defect` fixes and have no VEX entries. To add a new patch:
download it and its `.sig` from https://ftp.gnu.org/gnu/bash/bash-5.3-patches/, verify with
`gpg --verify`, then add an entry to `patches.json`. `download_bash.sh` no longer fetches patches.

## glibc/2.44

Cherry-picks from the upstream stable branch `release/2.44/master` (sourceware.org), made with
`git format-patch`, excluding `NEWS`. Apply in order; they depend on each other only through
file context. Test-only commits were left out and test hunks that depend on commits not taken
were dropped (0011 is `iconvdata/uhc.c` only).

| Patch | CVE | Upstream commit |
|---|---|---|
| 0001-stdlib-strfmon | CVE-2026-19499 | `63b53df549` |
| 0002-iconvdata-shift_jisx0213 | CVE-2026-77117 | `6f9b2bfa50` |
| 0003-iconvdata-euc_jisx0213 | CVE-2026-80489 | `cb61572ea3` |
| 0004-libio-ccs | CVE-2026-18374 | `0b4e41fc51` |
| 0005-resolv-search-list | CVE-2026-8674 | `1f50262410` |
| 0006-nscd-alloca | CVE-2026-89092 | `c90398e005` |
| 0007-powerpc-strncasecmp | CVE-2026-97399 | `34106fee69` (PowerPC only: `not_affected` in the SBOM) |
| 0008-intl-language | CVE-2026-84243 | `438677ef49` |
| 0009-regex-double-free | CVE-2026-100290 | `fcfb867c58` |
| 0010-scanf-wide | CVE-2026-115819 | `063fdd4c7e` |
| 0011-iconvdata-uhc | CVE-2026-121757 | `a19add984c` |
| 0012-intl-output-charset | CVE-2026-136270 | `360590d3b2` (master; not yet on the 2.44 branch) |
| 0013-misc-tdelete | CVE-2026-19542 | `d6ff274313` |
| 0014-elf-origin-at-secure | CVE-2026-86805, CVE-2026-95818 | `6b48c0b29c` |
| 0015-posix-glob | CVE-2026-126765 | `809fd7179d` |
| 0016-iconv-iso-2022-cn-ext | CVE-2026-121758 | `625054f30f` |
| 0017-iconvdata-ibm1390 | CVE-2026-124024 | `18d998ebe1` (matched by description) |
| 0018-wcrtomb-cp1255 | CVE-2026-146838 | `622b721b23` (master; not yet on the 2.44 branch) |

Remaining gaps (CVEs with no fix available, other branch commits) are in `glibc/2.44/README.md`.