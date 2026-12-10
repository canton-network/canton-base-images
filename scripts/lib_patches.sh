#!/usr/bin/env bash

# Copyright 2026 Digital Asset (Switzerland) GmbH and/or its affiliates. All rights reserved.
# SPDX-License-Identifier: Apache-2.0

#
# Shared patch step for the build_*.sh scripts (source this file; needs a `log` function).
# See patches/README.md.
#

# Apply every *.patch in <patch_dir> (name order) to the extracted tree <target_dir>.
#
#   apply_patches <label> <patch_dir> <target_dir> <strip_level> <log_file>
#
# patch is run with --force (never prompt, never assume a patch is already reversed),
# --fuzz=0 (context must match exactly; offsets are still allowed) and
# --no-backup-if-mismatch (no stray .orig files). A missing <patch_dir> means the
# version is built unpatched.
#
# If a patch fails, the half-patched tree is NOT deleted: it is renamed to
# <target_dir>.patch-failed so the *.rej files and the partial result can be
# inspected, and the patch output is kept in <log_file>. Because <target_dir> no
# longer exists, the next run extracts and patches again from scratch instead of
# silently building a half-patched tree. --clean removes the .patch-failed trees.
apply_patches() {
    local label="$1" patch_dir="$2" target_dir="$3" strip="$4" log_file="$5"

    if [[ ! -d "$patch_dir" ]]; then
        log "No patches for ${label}, skipping..."
        return 0
    fi

    mkdir -p "${log_file%/*}"
    : > "$log_file"

    local patch_file
    for patch_file in "$patch_dir"/*.patch; do
        [[ -e "$patch_file" ]] || continue
        log "Applying ${patch_file##*/} to ${label}..."
        echo "=== ${patch_file##*/}" >> "$log_file"
        # Capture the exit status without a pipe, so it does not depend on pipefail/set -e.
        local out rc=0
        out=$(patch -p"$strip" --force --fuzz=0 --no-backup-if-mismatch \
                -d "$target_dir" < "$patch_file" 2>&1) || rc=$?
        echo "$out" | tee -a "$log_file"
        if (( rc != 0 )); then
            local failed_dir="${target_dir}.patch-failed"
            rm -rf "$failed_dir"
            mv "$target_dir" "$failed_dir"
            log "ERROR: ${patch_file##*/} failed to apply to ${label}."
            log "  Failed tree kept at: ${failed_dir} (look for *.rej files)"
            log "  Patch output:        ${log_file}"
            log "  The next run extracts and patches again from scratch."
            return 1
        fi
    done
}
