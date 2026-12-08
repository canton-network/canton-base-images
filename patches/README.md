# Patches

Layout: `patches/<application>/<version>/NNNN-description-CVE-ID.patch`

`scripts/build_busybox.sh` applies every `*.patch` in `patches/busybox/<BUSYBOX_VERSION>/`
(sorted by name, `-p1`) and `scripts/build_bash.sh` does the same for `patches/bash/<BASH_VERSION>/`
(`-p0`), right after extracting the source. A version with no directory is
built unpatched. When bumping a version in `artifacts.json`, review the old patches: drop
those fixed upstream and create a new `<version>/` directory for those still needed.

Each version directory also has a `patches.json` describing its patches (CVE, source URL,
the `CONFIG_*` option that compiles the affected code). `scripts/create_rootfs.sh` reads it
to write the patches into `/etc/sbom.cdx.json` as `pedigree.patches` on the component
plus a VEX entry for each patch that has a `cve` (patches without one, like the bash fixes,
are listed in the pedigree only): `resolved_with_pedigree` if the variant's busybox config enables
that option (or has no `config` key), otherwise `not_affected` / `code_not_present`. Add an entry to `patches.json`
whenever you add a patch.

Already-extracted build trees are not re-patched; use `--clean` after adding patches.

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
