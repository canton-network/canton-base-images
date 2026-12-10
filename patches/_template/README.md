# <application> <version> patches: how each one was qualified

Copy this file to `patches/<application>/<version>/README.md` and fill in every section.
Delete the guidance in angle brackets. Keep it factual: say what was checked and what was not.

<One paragraph: why the pinned release needs patches (e.g. "no tagged release contains these fixes as of
YYYY-MM-DD") and what `patches.json` is for.>

## How a patch was accepted

<The criteria every patch had to meet. Suggested minimum:>

1. It fixes a named CVE (or a documented defect) that was tied to a code location by at least one source.
2. The patch is an upstream commit, or a distro patch for this exact version whose header names the upstream origin.
3. It applies cleanly in order to the unmodified release tarball.
4. The component still builds for every variant/architecture.

## Provenance per patch

| Patch | CVE | Where the patch text came from | How it was matched to the CVE |
|---|---|---|---|
| 0001-... | CVE-YYYY-NNNNN | <exact URL or file path, upstream commit hash, or distro package + version + file name> | <what linked this patch to the CVE: commit message, distro changelog, advisory, ...> |

Explain any patch that is **not** a direct upstream commit (for example taken from a distro): why that
source was used, whether the file was edited, and its `pedigree` type (set `type` in `patches.json`; see `patches/README.md`).

### How the fix was found

<Which advisory, tracker or changelog listed the fix, the fix commit(s), and how the commit on this release
branch was matched to the CVE. Say if it was matched only by description, or if it comes from a newer branch
(master) because the release branch does not have it yet.>

## Edits made to the patch

<List anything changed from the source: dropped hunks (NEWS, tests that depend on commits not taken),
regenerated files, renamed files. Write "none" if unmodified.>

## SBOM state

<Per variant: which patches are `resolved_with_pedigree` and which are `not_affected`, and why
(config option absent, other architecture, ...).>

## Verified, and what was not

<What you actually ran: applied cleanly, built for which variants, runtime test of which fix.
State plainly what was not tested.>

## Caveats and known gaps

<Sources that disagree, CVEs for this version with no fix available, fixes that were skipped and why.>

## When bumping this component

<Which patches to re-check against the new release and how (changelog, `git log` for the commit subjects).>
