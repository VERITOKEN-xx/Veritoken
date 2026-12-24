# Documentation Link Maintenance

A repeatable procedure for finding broken or stale repository-relative links
across all Markdown files. It extends the per-file check in
[CONTRIBUTING.md → Checking Documentation Links](../CONTRIBUTING.md#checking-documentation-links),
which covers only the pages a pull request touches.

> **Scope and assumptions**
> - The repository does not run a Markdown link checker in CI. This procedure
>   uses only `git`, `grep`, `sed`, and `bash`; nothing needs to be installed.
> - Run every command from the repository root. Only files tracked by git are
>   scanned, so `node_modules/` and `target/` are skipped.
> - External `http(s)://` and `mailto:` links are not checked automatically.
>   See [External links](#4-external-links).

---

## When to run it

| Trigger | Run |
|---|---|
| Before tagging a release (see [release-process.md](release-process.md)) | All steps |
| A Markdown file is renamed, moved, or deleted | Steps 1, 3 |
| A heading is renamed in a page other pages link to | Step 2 |
| Any pull request that edits Markdown | The per-file check in [CONTRIBUTING.md](../CONTRIBUTING.md#checking-documentation-links) |

## 1. Missing files

Lists every relative link whose target file or folder does not exist.
Anchors are stripped before the check; step 2 checks them.

```bash
git ls-files '*.md' | while read -r file; do
  dir=$(dirname "$file")
  grep -oE '\]\([^)]+\)' "$file" \
    | sed -E 's/^\]\(//; s/\)$//' \
    | grep -vE '^(https?:|mailto:|#)' \
    | sed -E 's/#.*$//; s/ .*$//' \
    | sort -u \
    | while read -r target; do
        [ -z "$target" ] && continue
        case "$target" in /*) path=".${target}" ;; *) path="$dir/$target" ;; esac
        [ -e "$path" ] || echo "broken: $file -> $target"
      done
done
```

No output means every relative link resolves to a file or folder.

## 2. Missing anchors

Lists every `page.md#anchor` or `#anchor` link whose anchor does not match a
heading in the target page. Heading slugs follow GitHub's rule: lowercase,
punctuation removed, spaces replaced by `-`.

```bash
slugs() {
  grep -E '^#{1,6} ' "$1" \
    | sed -E 's/^#{1,6} +//; s/ +#*$//' \
    | tr '[:upper:]' '[:lower:]' \
    | sed -E 's/[^a-z0-9 _-]//g; s/ /-/g'
}

git ls-files '*.md' | while read -r file; do
  dir=$(dirname "$file")
  grep -oE '\]\([^)]*#[^)]+\)' "$file" \
    | sed -E 's/^\]\(//; s/\)$//; s/ .*$//' \
    | grep -vE '^(https?:|mailto:)' \
    | sort -u \
    | while read -r link; do
        target=${link%%#*}; anchor=${link#*#}
        if [ -z "$target" ]; then path=$file
        else case "$target" in /*) path=".${target}" ;; *) path="$dir/$target" ;; esac
        fi
        case "$path" in *.md) ;; *) continue ;; esac   # skip source-file line anchors
        [ -f "$path" ] || continue                     # reported by step 1
        slugs "$path" | grep -qxF "$anchor" || echo "missing anchor: $file -> $link"
      done
done
```

Known limits — check these by hand when the output looks wrong:

- Duplicate headings get `-1`, `-2` suffixes on GitHub; the script does not
  generate them, so links to a repeated heading are reported as missing.
- Lines starting with `#` inside code blocks (for example shell comments) are
  treated as headings, so a broken anchor that happens to match one is missed.
- Headings with emoji or non-ASCII characters may slug differently on GitHub.
- Anchors written in a different case than the slug are reported as missing.

## 3. Stale links

A stale link resolves but no longer points at what its text promises. Find
candidates with git history since the last sweep (replace the date):

```bash
since=2026-01-01

# Markdown files renamed or deleted since the last sweep
git log --since="$since" --diff-filter=RD --name-status --format= -- '*.md' | sort -u

# Where an old name is still referenced (repeat for each old path from above)
git grep -n 'docs/old-name.md' -- '*.md'
```

Then review by hand:

- [ ] Rows in the [README documentation table](../README.md#documentation) and
  [CONTRIBUTING.md → Documentation Maintenance Checklist](../CONTRIBUTING.md#documentation-maintenance-checklist)
  still describe what the linked page covers.
- [ ] Links into source files (for example `contracts/<name>/src/lib.rs`)
  still point at files that hold the described code.
- [ ] Guides whose ["applies to" label](documentation-version-labels.md) is
  older than the current release are flagged for review, not silently relinked.

## 4. External links

External links are not checked by these commands because results depend on
network access and third-party sites. Before a release, open the external links
in the pages changed since the last release and fix or remove dead ones. Record
that this was a manual check.

## 5. Fixing and recording

- Fix broken links in the same pull request only when the sweep is the purpose
  of that pull request. Otherwise open an issue labelled `documentation` and
  `docs: broken-link` (see the [triage workflow](../.github/triage-workflow.md)).
- Fix the link at its source: point it at the current file or heading rather
  than adding a redirect note.
- Record each sweep in the pull request or issue:

```text
Link sweep — <date>, commit <short SHA>
Step 1 (missing files):   <n> found, <n> fixed
Step 2 (missing anchors): <n> found, <n> fixed, <n> false positives
Step 3 (stale links):     reviewed since <date>; <notes>
Step 4 (external links):  manual / not checked
Environment limits:       <e.g. no network access, so step 4 skipped>
```
