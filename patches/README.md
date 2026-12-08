# Patches

Layout: `patches/<application>/<version>/NNNN-description-CVE-ID.patch`

`scripts/build_busybox.sh` applies every `*.patch` in `patches/busybox/<BUSYBOX_VERSION>/`
(sorted by name, `-p1`) right after extracting the source. A version with no directory is
built unpatched. When bumping a version in `artifacts.json`, review the old patches: drop
those fixed upstream and create a new `<version>/` directory for those still needed.

Each version directory also has a `patches.json` describing its patches (CVE, source URL,
the `CONFIG_*` option that compiles the affected code). `scripts/create_rootfs.sh` reads it
to write the patches into `/etc/sbom.cdx.json` as `pedigree.patches` on the busybox component
plus a VEX entry per CVE: `resolved_with_pedigree` if the variant's busybox config enables
that option, otherwise `not_affected` / `code_not_present`. Add an entry to `patches.json`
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
