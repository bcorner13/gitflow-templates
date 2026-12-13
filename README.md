# gitflow-templates

GitHub gitflow enforcement for personal repos on the Free plan: three repository rulesets, a guard
workflow, a hotfix approval gate, a bootstrap script and a pre-push secrets hook.

| Branch | Rule |
|---|---|
| `main` | PR only, from `develop`, `release/*` or `hotfix/*` |
| `develop` | PR only, from `feature/*`, `hotfix/*`, `release/*` or `main` (merge-back) |
| others | only `feature/*`, `release/*`, `hotfix/*` may be created |

- `protect-main.json` / `protect-develop.json`: no deletion, no force-push, PR required, required check
  `validate-gitflow`, Repository Admin bypass.
- `restrict-branch-names.json`: blocks creating any other branch name.
- `gitflow-guard.yml`: the `validate-gitflow` check, plus `hotfix-approval` (a `hotfix-gate` environment)
  for `hotfix/*` → `main`.
- `bootstrap-gitflow.sh [true|false]`: applies all of it to a GitHub user's public repos (dry run by
  default). Needs `gh` with the `workflow` scope.
- `hooks/pre-push`: blocks pushes containing private LAN addresses, `*.duckdns.org` names, or secrets
  found by [gitleaks](https://github.com/gitleaks/gitleaks). Install with
  `git config --global core.hooksPath <dir containing pre-push>`.
