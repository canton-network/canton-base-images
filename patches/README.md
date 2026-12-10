# Patches

Layout: `patches/<application>/<version>/NNNN-description-CVE-ID.patch`

`scripts/build_busybox.sh` applies every `*.patch` in `patches/busybox/<BUSYBOX_VERSION>/`
(sorted by name, `-p1`) and `scripts/build_bash.sh` does the same for `patches/bash/<BASH_VERSION>/`
(`-p0`), and `scripts/build_glibc.sh` for `patches/glibc/<GLIBC_VERSION>/` (`-p1`), right after extracting the source. A version with no directory is
built unpatched. When bumping a version in `artifacts.json`, review the old patches: drop
those fixed upstream and create a new `<version>/` directory for those still needed.

Each version directory also has a `patches.json` describing its patches (CVE, source URL,
the `CONFIG_*` option that compiles the affected code). `scripts/create_rootfs.sh` reads it
to write the patches into `/etc/sbom.cdx.json` as `pedigree.patches` on the component
plus a VEX entry for each patch that has a `cve` (a `not_affected` object in `patches.json`
forces `not_affected` with the given justification, e.g. for code of another architecture) (patches without one, like the bash fixes,
are listed in the pedigree only): `resolved_with_pedigree` if the variant's busybox config enables
that option (or has no `config` key), otherwise `not_affected` / `code_not_present`. Add an entry to `patches.json`
whenever you add a patch.

Already-extracted build trees are not re-patched; use `--clean` after adding patches.

## Adding a patch

1. Put the file in `patches/<application>/<version>/` as `NNNN-description-CVE-ID.patch` (next number in order).
   For a new application or version, copy `patches/_template/` first (`README.md` and `patches.json`).
2. Add an entry to that directory's `patches.json`. Required: `file`, `title`, `description`, `origin`, `url`.
   Add `cve` when there is one (`also_fixes` lists further CVEs fixed by the same patch), `config` (the `CONFIG_*` option that builds the code, busybox only) and
   `not_affected` when a variant cannot be affected. See `_template/patches.json`.
   For a patch taken from a distro or elsewhere, set `patch_url` (the file actually applied), `references` and
   `source_note`; the SBOM then points `diff.url` at that file and lists the references on the issue.
   Set `type` for the SBOM pedigree when the default is wrong. The default is `cherry-pick` for an `upstream`
   patch with a CVE and `backport` otherwise. CycloneDX meanings: `cherry-pick` = a commit taken from another
   branch of the same software; `backport` = code from a newer version applied to an older one; `unofficial` = not
   written by the software's maintainers (e.g. an outside contributor's list post that has no maintainer commit);
   `monkey` = changes runtime behavior.
3. Record how the patch was qualified in that directory's `README.md`: where the text came from, how it was
   matched to the CVE, edits made, what was built and tested. Add a row to its provenance table and a row
   here to the table for the version.
4. Run `./scripts/validate_patches.sh`. It checks that every patch has an entry and vice versa, that required
   fields are present, and that the README mentions each CVE.
5. Rebuild with `--clean` and confirm the patch applies and the component builds.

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