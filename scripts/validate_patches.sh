#!/usr/bin/env bash

# Copyright 2026 Digital Asset (Switzerland) GmbH and/or its affiliates. All rights reserved.
# SPDX-License-Identifier: Apache-2.0

#
# Check that every patches/<application>/<version>/ directory is complete:
# a README.md, a patches.json, a metadata entry for every *.patch file (and a
# patch file for every entry), the required fields, and each CVE mentioned in
# the README. Run it after adding a patch.
#
# Usage: ./scripts/validate_patches.sh
#

set -euo pipefail

readonly PATCHES_DIR="$(cd "${BASH_SOURCE[0]%/*}/.." && pwd)/patches"
errors=0

fail() {
    echo "ERROR: $*" >&2
    errors=$((errors + 1))
}

command -v jq >/dev/null || { echo "jq is required" >&2; exit 1; }

for dir in "${PATCHES_DIR}"/*/*/; do
    dir="${dir%/}"
    case "${dir}" in */_template) continue ;; esac
    name="${dir#"${PATCHES_DIR}"/}"
    json="${dir}/patches.json"
    readme="${dir}/README.md"

    [[ -f "${readme}" ]] || fail "${name}: README.md is missing (copy patches/_template/README.md)"
    if [[ ! -f "${json}" ]]; then
        fail "${name}: patches.json is missing"
        continue
    fi
    jq -e . "${json}" >/dev/null 2>&1 || { fail "${name}: patches.json is not valid JSON"; continue; }

    # Every patch file must have an entry, and every entry a file.
    for p in "${dir}"/*.patch; do
        [[ -e "${p}" ]] || continue
        jq -e --arg f "${p##*/}" '.patches | map(.file) | index($f)' "${json}" >/dev/null \
            || fail "${name}: ${p##*/} has no entry in patches.json"
    done
    while IFS= read -r f; do
        [[ -f "${dir}/${f}" ]] || fail "${name}: patches.json lists ${f} but the file does not exist"
    done < <(jq -r '.patches[].file' "${json}")

    # Optional pedigree type must be a CycloneDX patch type.
    while IFS= read -r t; do
        fail "${name}: invalid type '${t}' (use unofficial, monkey, backport or cherry-pick)"
    done < <(jq -r '.patches[] | select(has("type")) | .type | select(. as $t | ["unofficial","monkey","backport","cherry-pick"] | index($t) | not)' "${json}")

    # A patch without a cve needs an id (shown as the defect id in the pedigree).
    while IFS= read -r f; do
        fail "${name}: ${f} has no cve, so it needs an \"id\" field"
    done < <(jq -r '.patches[] | select((has("cve") | not) and ((.id // "") == "")) | .file' "${json}")

    # Required fields, CVE format, CVE mentioned in the README.
    while IFS=$'\t' read -r f cves missing; do
        [[ -z "${missing}" ]] || fail "${name}: ${f} is missing field(s): ${missing}"
        for cve in ${cves}; do
            [[ "${cve}" =~ ^CVE-[0-9]{4}-[0-9]+$ ]] || fail "${name}: ${f} has a malformed cve '${cve}'"
            if [[ -f "${readme}" ]] && ! grep -q -- "${cve}" "${readme}"; then
                fail "${name}: README.md does not mention ${cve}"
            fi
        done
    done < <(jq -r '.patches[] | [.file, (([.cve // empty] + (.also_fixes // [])) | join(" ")),
        ([("title","description","origin","url") as $k | select((.[$k] // "") == "") | $k] | join(","))] | @tsv' "${json}")
done

if (( errors > 0 )); then
    echo "${errors} problem(s) found" >&2
    exit 1
fi
echo "patches OK"
