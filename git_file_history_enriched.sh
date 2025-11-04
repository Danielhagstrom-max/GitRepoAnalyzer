#!/usr/bin/env bash
# =============================================================================
# git_file_history_enriched.sh
# -----------------------------------------------------------------------------
# Description:
#   Extracts the complete file-level commit history from a Git repository
#   and enriches it with metrics useful for code ownership analysis.
#
#   The output CSV includes:
#     - commit: Git commit hash
#     - author: Author of the commit
#     - date: Commit date (ISO format)
#     - added / deleted: Lines added or removed in that commit
#     - file: File path
#     - file_commit_index: Sequential commit count per file
#     - unique_authors: Number of distinct authors who touched the file
#     - primary_author_ratio: Fraction of commits by the most active author
#
# Use Case:
#   Identify single-owner or lightly-collaborated files to assess bus-factor
#   risk and knowledge gaps in a software project.
#
# Requirements:
#   - Bash
#   - Git repository in the current working directory
#   - AWK (gawk recommended)
# =============================================================================

set -euo pipefail  # Exit on error, unset variable, or pipeline failure

# -----------------------------------------------------------------------------
# Variables
# -----------------------------------------------------------------------------
OUTFILE="git_file_history_enriched.csv"
TMPBASE=$(mktemp)  # Temporary folder/file prefix
trap "rm -f $TMPBASE"* EXIT  # Clean up temp files on exit

# -----------------------------------------------------------------------------
# Step 1: Extract raw per-commit file changes
# -----------------------------------------------------------------------------
# Uses `git log --numstat -M` to get:
#   - commit hash, author, date
#   - added / deleted lines per file
#   - file path
#
# The output is written to a temporary CSV.
echo "commit,author,date,added,deleted,file" > "$TMPBASE.base.csv"

git log --numstat -M --date=iso --pretty=format:'---%n%H|%an|%ad' |
awk -F'|' '
BEGIN { OFS = "," }
# Detect commit header lines: "<hash>|<author>|<date>"
NF==3 && $1 !~ /^[0-9-]+$/ {
    commit = $1; author = $2; date = $3; next
}
# Detect file-change lines: "<added>\t<deleted>\t<file>"
NF==1 && $0 ~ /^[0-9-]+\t[0-9-]+\t/ {
    split($0, parts, "\t")
    added = parts[1]; deleted = parts[2]; file = parts[3]
    gsub(/,/, "_", file)  # Remove commas from filenames to avoid CSV issues
    print commit, author, date, added, deleted, file
}
' >> "$TMPBASE.base.csv"

# -----------------------------------------------------------------------------
# Step 2: Sort by commit date and compute file_commit_index
# -----------------------------------------------------------------------------
# Sort all entries chronologically (oldest first) and compute a sequential
# index for each file showing how many commits it has received.
tail -n +2 "$TMPBASE.base.csv" | sort -t, -k3 > "$TMPBASE.sorted.csv"

awk -F',' '
BEGIN { OFS=","; print "commit,author,date,added,deleted,file,file_commit_index" }
{
    file = $6
    count[file]++                # Increment commit index for this file
    print $0, count[file]
}
' "$TMPBASE.sorted.csv" > "$TMPBASE.indexed.csv"

# -----------------------------------------------------------------------------
# Step 3: Compute per-file metrics: unique_authors and primary_author_ratio
# -----------------------------------------------------------------------------
# For each file:
#   - Count number of distinct authors (unique_authors)
#   - Determine the fraction of commits by the most active author
# This helps identify single-owner or lightly-shared files.
awk -F',' '
NR>1 {
    file = $6; author = $2
    file_commits[file]++
    file_author_commits[file,author]++
    lines[NR]=$0     # Store the original CSV line for later output
    files[NR]=file   # Keep track of the file per line
}
END {
    # Compute metrics per file
    for (f in file_commits) {
        n_authors=0; max_by_one=0
        for (key in file_author_commits) {
            split(key, arr, SUBSEP)
            file_key=arr[1]; author_key=arr[2]
            if (file_key==f) {
                n_authors++
                if (file_author_commits[key]>max_by_one) max_by_one=file_author_commits[key]
            }
        }
        unique[f]=n_authors
        ratio[f]=max_by_one/file_commits[f]
    }

    # Print header
    print "commit,author,date,added,deleted,file,file_commit_index,unique_authors,primary_author_ratio"

    # Output enriched CSV by appending metrics to original lines
    for (i=1;i<=NR;i++) {
        f = files[i]
        print lines[i]","unique[f]","ratio[f]
    }
}
' "$TMPBASE.indexed.csv" > "$OUTFILE"

echo "✅ Enriched CSV written to $OUTFILE"
