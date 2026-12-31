---
name: commit
description: >-
  Run the repository's read-only pre-commit audit and, only after explicit user
  confirmation, commit already-staged changes, create the separate progression
  changelog commit, and optionally push both commits to origin. Use when the user
  invokes /commit or asks to run this repository's commit workflow.
user-invocable: true
disable-model-invocation: true
---

# Repository Commit and Progression Changelog Workflow

This is the sole repository commit skill. It supports GitHub Copilot's `/commit`
slash command and the existing OpenCode `/commit` command. Preserve the existing
changelog format, timestamp/hash chain, helper script behavior, separate changelog
commit, and push capability. The helper is [scripts/update_changelog.py](./scripts/update_changelog.py).

## Safety rules

- The audit phase is read-only. Do not write files, stage, unstage, commit, push,
  reset, checkout, or run a formatter/build that changes files during the audit.
- Do not show file contents, diffs, remote URLs, environment values, device serials,
  keylogger contents, credentials, tokens, or secrets in the audit report.
- Report paths and Git status only. Never echo potentially sensitive command output.
- Do not stage or commit anything before the user explicitly answers yes to the exact
  question **“Commit these files?”**. After that answer, ask for a commit message
  before creating the primary commit. Stage only `CHANGELOG.md` for its separate
  commit, and only as part of the confirmed workflow.
- Do not use `git reset` to alter the user's index. If `CHANGELOG.md` or a protected
  file is staged, stop and ask the user to correct the staging themselves.
- Ask for separate explicit approval before pushing. Never force-push.
- A refusal, unclear answer, or anything other than an explicit affirmative means
  stop without writes.

## Phase 1 — Read-only audit

Collect and present the complete report before asking for approval.

### 1. List repository files

List file paths (not file contents) recursively inside `Source-Code/`, `apk/`,
`assets/`, and `setup/`. Include tracked and untracked files. Exclude
any path containing a `.dart_tool/`, `build/`, or `.idea/` directory, any `*.iml`,
and `Source-Code/android/local.properties` (also exclude any nested
`android/local.properties`). Do not follow symlinks. If a directory is missing,
report it as missing. Do not print other repository paths in this section.

On Windows PowerShell, use a path-only listing equivalent to:

```powershell
$roots = 'Source-Code','apk','assets','setup'
Get-ChildItem -LiteralPath $roots -Recurse -File -Force -ErrorAction SilentlyContinue |
  Where-Object {
    $_.FullName -notmatch '[\\/](\.dart_tool|build|\.idea)[\\/]' -and
    $_.Name -notlike '*.iml' -and
      $_.FullName -notmatch '[\\/]android[\\/]local\.properties$'
  } |
  ForEach-Object { Resolve-Path -Relative $_.FullName }
```

Prefer a simpler equivalent if it preserves these exclusions and includes untracked
files. On other shells, use a recursive path-only listing with the same exclusions.

### 2. Check tools and configuration

Check installation without exposing configuration values:

| Check | PASS when | Otherwise |
|---|---|---|
| Flutter | `flutter --version` succeeds and `Source-Code/pubspec.yaml` exists | `MISSING` |
| Git | `git --version` succeeds and the repository is recognized | `MISSING` |
| Python | `python --version` (or `py -3 --version` on Windows) and the selected launcher's helper `--help` check succeed | `MISSING` |
| ADB | `adb version` succeeds; report only whether `adb devices` responds and the number of connected devices, never serials | `MISSING` if unavailable or not responding |
| OpenCode | `opencode --version` succeeds, `opencode.json` parses, and its `skills` and `commands.commit` entries point to the active skill and commit command | `MISSING` |

Report `PASS` or `MISSING` for each. Do not claim a command is configured based only
on a file's existence; validate the safe, non-secret structural facts described above.

### 3. Verify repository workflow wiring

Check presence and safe structural consistency of:

- `.github/skills/commit/SKILL.md` (active Copilot skill)
- `.github/skills/commit/scripts/update_changelog.py` (preserved helper)
- `setup/AGENTS.md`, `setup/COMMIT_COMMAND.md`, and `opencode.json`
- `CHANGELOG.md` and `setup/keylogger/Windows/logs/`

Check whether at least one `.log` file exists in the keylogger log directory, but do
not open it or reveal its filename/content. State explicitly that log contents were
not read. Report each expected item as `PASS` or `MISSING` and list configuration
mismatches without dumping configuration contents or URLs.

### 4. Report Git state

Report current branch, whether the `origin` remote exists (never print its URL), and
separate path lists for staged, unstaged, and untracked files. Do not print diffs,
file contents, credential-like values, or remote URLs. If Git state cannot be
queried, report the check as `MISSING` with a brief reason.

### 5. Present audit and request approval

Present the full report with sections for:

1. Files in the four requested directories.
2. Flutter, Git, Python, ADB, and OpenCode `PASS` / `MISSING` checks.
3. Workflow wiring and keylogger-log existence checks.
4. Branch, `origin` presence, staged, unstaged, and untracked paths.
5. Issues or missing items requiring attention.

Then ask exactly: **Commit these files?** Wait. Do not proceed on an ambiguous reply.
If the user declines, end without changes.

## Phase 2 — Confirmed commit workflow

Proceed only after an explicit affirmative answer to the audit question.

1. Re-check staged path names and Git state. If they changed since the audit, report
   the difference and ask **“Commit these files?”** again. Never stage user files.
2. Stop before any commit if there are no staged files, `CHANGELOG.md` is staged, a
   protected file is staged (including `android/local.properties`, `.env` files,
   private keys, or credential files), the branch is detached, `origin` is missing,
   or Python/the helper is unavailable. Ask the user to fix the condition; do not
   alter the index, create a partial commit, or invent a remote.
3. List the staged paths and ask: **“What commit message would you like to use for
   this commit?”** Wait for the user's response. Do not print staged diffs. Summarize
   changes from safe path/status information; do not claim to have inspected file
   contents that were not inspected.
4. Create the primary commit using only the already-staged files and the exact
   user-provided message. Do not pass `-a`, add paths, or otherwise expand the staged
   set. Capture the new short hash and resolve the previous primary/changelog hashes
   using Git history as the existing helper workflow does.
5. Prepare a 3–4 line plain-English Progression Summary. For the 3–4 line Keylogger
   Report, state only whether a latest log exists and that its contents were not read
   or compared for privacy. Do not infer keystrokes or claim a comparison occurred.
6. Run the bundled helper from the repository root (`python` or, on Windows, `py -3`)
   to prepend the existing-format
   entry to `CHANGELOG.md` and create its separate commit. Supply `--from-git`, the
   user's commit message if needed, `--summary`, `--keylog-comparison`, and
   `--auto-commit`. Do not supply `--auto-push` here. The helper stages only
   `CHANGELOG.md`; this is allowed only because the user explicitly approved this
   workflow. Do not edit the helper or bypass its changelog format.
7. Report both commit hashes and the changelog entry result. Ask exactly:
   **“Push both commits to origin?”** and wait for explicit affirmative approval. If
   declined, leave both local commits intact and report that they were not pushed.
8. Only after push approval, run `git push -u origin HEAD` (never force-push). Report
   the actual push result; do not claim a successful push if the command fails.

## Changelog helper compatibility

The helper remains the source of truth for the existing progression entry format,
IST timestamp, previous-hash chain, and separate `docs(changelog): record progression
for <hash>` commit. Preserve these behaviors and do not modify the helper as part of
this skill migration.
