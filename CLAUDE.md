# gitflow-templates — Project Instructions

Source of truth for the gitflow enforcement on Bradley's GitHub repos (rolled out 2026-12-12/13 to 21
repos: 17 public `bcorner13` + 4 `bradleycorner` org). Full write-up of how it behaves:
`~/Projects/CornerCAD/CLAUDE.md` → *Enforcement*. The new-repo checklist that uses this repo is in the
global `~/.claude/CLAUDE.md` → *New repo setup*.

## What's here
| File | Used by |
|---|---|
| `protect-main.json`, `protect-develop.json`, `restrict-branch-names.json` | Repo ruleset bodies (`POST`/`PUT repos/<owner>/<repo>/rulesets`) |
| `gitflow-guard.yml` | Committed to `.github/workflows/` on `main` + `develop` of every gitflow repo |
| `bootstrap-gitflow.sh` | Applies all of the above to every public, non-archived, non-fork `bcorner13` repo. `true` (default) = dry run, `false` = live. Idempotent. |
| `hooks/pre-push` | Global pre-push hook: real LAN IPs, `*.duckdns.org`, gitleaks |

## Machine wiring (this Mac) — symlinks, so edit the files HERE
- `~/bootstrap-gitflow.sh` → `bootstrap-gitflow.sh`
- `~/.git-hooks/pre-push` → `hooks/pre-push`, with `git config --global core.hooksPath ~/.git-hooks`
- On a new machine: clone to `~/Projects/gitflow-templates`, recreate both symlinks, set `core.hooksPath`,
  `brew install gitleaks`, `gh auth refresh -h github.com -s workflow`.

## Changing a template
1. Edit it here on a `feature/*` branch; PR into `develop` like any repo.
2. Roll it out: `bootstrap-gitflow.sh` **only creates missing items** — it does not update an existing
   ruleset or workflow file. Pushing a change to existing repos needs an update pass (`PUT .../rulesets/<id>`,
   contents API with the file's `sha`), then verification against the template.
3. Verify: live ruleset == template (ignore the `dismissal_restriction` block GitHub drops on save);
   workflow blob == `git hash-object gitflow-guard.yml`.

## Environment / access
- `gh` as `bcorner13` with scopes `repo` + **`workflow`** (without `workflow`, writing `.github/workflows/*`
  returns a misleading **404**). Org-level ruleset endpoints would need `admin:org`, but `bradleycorner` is a
  **Free** org, so it has no org-wide rulesets: org repos get the per-repo templates by hand.
- `gh api … -q` prints a 404's error JSON on **stdout**: test the exit code, never "non-empty output".
- No LAN IPs, hostnames or keys in this repo (it is public). The hook enforces that on push.
