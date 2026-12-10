# busybox 1.38.0 patches: how each one was qualified

BusyBox 1.38.0 is the newest tagged release and none of the fixes below were in a tagged release when
these patches were chosen (2026-11-24), so they are applied on top of `busybox-1.38.0.tar.bz2`.
`patches.json` is the machine-readable record used for the SBOM; this file records the reasoning.

## How a patch was accepted

A patch went in only if all of these held:

1. It fixes a specific CVE id, and the id was tied to a code location (applet, function) by at least one source.
2. The patch is either an upstream busybox commit or a patch that Debian ships for this exact version
   (`1:1.38.0-3`) with a header pointing at the upstream mailing-list post.
3. It applies cleanly with `patch -p1` to the unmodified 1.38.0 tarball, in numeric order.
4. The busybox build still compiles for all four variants (amd64/arm64, regular/full).

## Provenance per patch

| Patch | CVE | Where the patch text came from | How it was matched to the CVE |
|---|---|---|---|
| 0001-tftpd | CVE-2026-136411 | Upstream commit `b67f7b7d14ac` (Denys Vlasenko), fetched as `https://github.com/mirror/busybox/commit/b67f7b7d14ac.patch` | Commit subject "tftpd: make DIR argument work for non-root too, strip leading /" matches the CVE description (absolute path traversal in tftpd). Cross-references found: strix.ai CVE page and a PingCAP artifacts PR that builds from this commit. |
| 0002-ash-ifsbreakup | CVE-2026-38754 | Upstream commit `a448b6d5` (Sanghyun Park, 2026-06-18), fetched from the same GitHub mirror | Commit message describes the stale IFS region state in `ifsbreakup()`, which is the CVE location. Cross-references: SentinelOne, odi-oss PR and an OpenEmbedded patch for this CVE. The patch itself is a port of dash's fix. |
| 0003-ash-evalfun | CVE-2026-38755 | `sources.debian.org`, busybox `1:1.38.0-3`, `debian/patches/ash-fix-stack-overflow-in-evalfun-CVE-2026-38755.patch` | Debian's changelog for 1.38.0-3 lists the CVE and the patch name carries the id. Patch header: `Origin: upstream, https://lists.busybox.net/pipermail/busybox/2026-June/092354.html`, `Bug-Debian: https://bugs.debian.org/1142472`. |
| 0004-awk-awk_sub | CVE-2026-38753 | `sources.debian.org`, same package, `debian/patches/awk-fix-use-after-free-in-awk_sub-CVE-2026-38753.patch` | Same as above. Header origin: `.../2026-June/092352.html`. |
| 0005-awk-evaluate | CVE-2026-38752 | `sources.debian.org`, same package, `debian/patches/awk-fix-stack-overflow-in-evaluate-CVE-2026-38752.patch` | Same as above. Header origin: `.../2026-June/092351.html`. This CVE did not appear in the NVD/aggregator results I found first. It was added because Debian's changelog lists it alongside the other three. |

### Disabled TFTP
Patch 0001-tftpd was applied to the code, but TFTP has been disabled in the configuration for all images.

### Why 0003-0005 come from Debian and not from a busybox commit

At the time there was no commit hash for these three in the upstream git tree I could reach. They exist
only as patch emails on the busybox mailing list (June 2026), written by Sanghyun Park, who also wrote the
upstream fix in 0002. Debian took those emails verbatim as quilt patches and kept the list URL in the
`Origin:` line. I downloaded Debian's copies rather than scraping the list archive because they are
already in `git format-patch` form, are the exact files Debian ships against 1.38.0, and keep the
attribution in the header. The files here are byte-for-byte what Debian serves; nothing was edited.
In the SBOM they are `pedigree.patches` of type `unofficial`, set with `"type": "unofficial"` in `patches.json`.
CycloneDX defines that as a patch not developed by the maintainers of the software being patched; these were written
by an outside contributor and were not a maintainer commit. They are not `backport` (no code is taken from a newer
release) and not `cherry-pick` (no upstream commit). If upstream later commits them, change the type.

## Caveats

- Sources disagree on the bug class of CVE-2026-38755 (heap overflow in `evalcommand()` in some aggregators,
  stack overflow through recursion in `evalfun()` in others) and of CVE-2026-38754 (heap overflow vs
  out-of-bounds read). The CVE id and affected file agree everywhere. I followed the patch contents: the
  Debian patch fixes unbounded recursion in `evalfun()`. NVD returned 403 from the sandbox at the time, so
  the NVD wording itself was not read directly.
- The tftpd fix makes `DIR` work for non-root and strips the leading `/`. It does not remove the exposure of
  running tftpd with no restriction at all; disabling `CONFIG_TFTPD` is the stronger mitigation.
- CVE-2026-136411 has no CVSS data in the SBOM because only one source gave a score.
- Whether a variant is `resolved_with_pedigree` or `not_affected` in the SBOM depends on its config: the
  regular variant has no ash, awk or tftpd, so all five are `code_not_present` there.

## When bumping busybox

Check whether a newer release or Debian version already contains these (`git log` for the commit subjects,
or the Debian changelog), drop those that do, and create a new `<version>/` directory for the rest.
