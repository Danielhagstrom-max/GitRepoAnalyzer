# Git Repo Analyzer

A bash script to extract the file-level commit history of a Git repository, providing insight for code ownership and single points of failure from a team composition perspective.

This could help teams identify **single-owner files**, **bus-factor risks**, and **knowledge gaps** in a codebase. It is also possible to identify **hotspot files**, ergo candidates for refactoring and responsibility splitting.

Less useful learnings (but arguably interesting depending on your disposition) could be "dead" files, e.g. last modification was very long ago. That could mean the file is forgotten, or simply perfect as it is :)

---

## Features

- Extracts commit history per file from a Git repository
- Tracks:
  - Lines added / deleted per commit
  - Sequential commit index per file (`file_commit_index`)
  - Number of distinct authors per file (`unique_authors`)
  - Fraction of commits by the most active author (`primary_author_ratio`)
- Outputs a **CSV** suitable for visualization (e.g., [SandDance](https://microsoft.github.io/SandDance/))  
- Handles file renames with Git's `-M` flag

---

## Installation

This script requires:

- Bash
- Git
- AWK (`gawk` recommended)

Clone this repository:

```bash
git clone <repo_url>
cd <repo_name>
```

Make the script executable:

```bash
chmod +x git_file_history_enriched.sh
```

## Usage

Run the script inside a Git repository:

```bash
./git_file_history_enriched.sh
```

This will produce:

```bash
git_file_history_enriched.csv
```

That csv should have the following columns:

| Column               | Description                                        |
| -------------------- | -------------------------------------------------- |
| commit               | Git commit hash                                    |
| author               | Author of the commit                               |
| date                 | Commit date (ISO format)                           |
| added                | Lines added in this commit                         |
| deleted              | Lines deleted in this commit                       |
| file                 | File path                                          |
| file_commit_index    | Sequential count of commits for this file          |
| unique_authors       | Number of distinct authors who touched this file   |
| primary_author_ratio | Fraction of commits done by the most active author |

## Example Use Cases

Bus-factor analysis: Identify files owned by a single developer.

Knowledge gap assessment: Find files with few contributors.

## Visualization

Use SandDance or Excel to create:

- Bar charts showing file commit history

- Heatmaps of primary_author_ratio to spot single-owner files

### Examples

Using Microsoft Sanddance for visualization, across a repo, structuring your data as shown in the screenshot you could "ask"
> Which files are only touched by mostly one author?

![Example image of a single individual ownership risk](sanddance_example.png)
One way to read this data could be:
> Juha might be the only one who knows how these red/orange-marked files work

And if filtering for a single file, the question could be
> Which users have touched this file over time

![Example image of a single file with individual ownership risk](sanddance_example2.png)
One way to read this image could be
> Several people have touched this file over time, but its mostly Juha.

## Limitations

### Calculated fields

This script calculates `unique_authors` and `primary_author_ratio` as of the latest commit for each file.
That means every row in the CSV reflects the current ownership metrics, not how they evolved over time.

As a result, it’s best used to identify today’s ownership hotspots, not to track historical improvements in knowledge sharing.
With some modifications, it could be extended to compute these values per commit (i.e., over time), but that’s outside the scope of this initial implementation.

### File renames

Handles file renames via [Git's -M flag](https://git-scm.com/docs/git-log#Documentation/git-log.txt--Mn) with default thresholds, which at writing moment means a 50% similarity index. Tweak this value if needed.

## Notes and tricks

- Chronological commit sorting ensures file_commit_index represents historical order.

- Works for standard branches by default; can be extended to include all branches with git log --all.

- .gitmailmap files can be used to map the same human across several user names and emails. [See documentation](https://git-scm.com/docs/gitmailmap).

## License

MIT License. Feel free to use and adapt this script for internal or open-source projects.
