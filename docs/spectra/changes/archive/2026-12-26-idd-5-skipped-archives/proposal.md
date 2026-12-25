## Problem

`punct_check` on a directory leaves out every `.tex` file whose path contains `_archive`. When it checked at least one other file, the report does not mention them and can say ✅. A user whose folder or file happens to have such a name, for example `web_archive.tex`, cannot see that it was not checked.

## Root Cause

`punctCheck` filters the files by their full path and keeps only how many it removed. Only the sentence for a directory without any checked file uses that number. The full path also holds the names above the given directory, so a directory inside an archive cannot be checked at all.

## Proposed Solution

The walk through the directory keeps, for each file it skips, the path down to the first name that contains `_archive`, counted from the given directory. The report ends with the number of skipped files and one line for each of those paths. When files were skipped and nothing was found, the sentence says that it speaks of the checked files. Names above the given directory do not count.

## Non-Goals

- Which names count as an archive, and a parameter to choose what is skipped.
- Single files, which are checked whatever their path is.

## Success Criteria

- Every report on a directory with skipped files says how many and where they are.
- A directory that the caller names is checked, also when it lies inside an archive.

## Impact

- Affected specs: punct-check
- Affected code:
  - Modified: Sources/che-latex-mcp/NewTools.swift, Tests/che-latex-mcpTests/PunctCheckTests.swift, README.md, CHANGELOG.md
