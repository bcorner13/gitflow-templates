#!/usr/bin/env bash
set -euo pipefail
export GH_PAGER=""

DRY_RUN="${1:-true}"
OWNER="bcorner13"
REVIEWER_ID=$(gh api "users/${OWNER}" --jq '.id')
TEMPLATE_DIR="$HOME/Projects/gitflow-templates"
WORKFLOW_SRC="$HOME/Projects/gitflow-templates/gitflow-guard.yml"

WF_B64=$(base64 < "$WORKFLOW_SRC" | tr -d '\n')

# Fetch all non-archived public source repos under bcorner13
REPOS=$(gh repo list "$OWNER" --visibility public --source --no-archived --limit 100 --json name --jq '.[].name')

for REPO in $REPOS; do
  case "$REPO" in
    terraform*|ibmmq*|mule*|chef*|atom*|spade*|puppet*)
      echo "[SKIP] ${OWNER}/${REPO} (excluded prefix)"
      continue
      ;;
  esac

  echo "=== ${OWNER}/${REPO} ==="

  if [ "$DRY_RUN" != "false" ]; then
    echo "  [DRY RUN] Would bootstrap develop, gitflow-guard.yml, hotfix-gate, and 3 rulesets"
    continue
  fi

  # 1. Create develop from main if missing
  MAIN_SHA=$(gh api "repos/${OWNER}/${REPO}/git/ref/heads/main" --jq '.object.sha')
  if ! gh api "repos/${OWNER}/${REPO}/git/ref/heads/develop" >/dev/null 2>&1; then
    gh api --method POST "repos/${OWNER}/${REPO}/git/refs" \
      -f ref="refs/heads/develop" -f sha="$MAIN_SHA" >/dev/null
    echo "  [+] Created develop branch"
  fi

  # 2. Add .github/workflows/gitflow-guard.yml to main and develop if missing
  for BRANCH in main develop; do
    if ! gh api "repos/${OWNER}/${REPO}/contents/.github/workflows/gitflow-guard.yml?ref=${BRANCH}" >/dev/null 2>&1; then
      gh api --method PUT "repos/${OWNER}/${REPO}/contents/.github/workflows/gitflow-guard.yml" \
        -f message="ci: add gitflow-guard workflow" \
        -f content="$WF_B64" \
        -f branch="$BRANCH" >/dev/null
      echo "  [+] Added gitflow-guard.yml to ${BRANCH}"
    fi
  done

  # 3. Configure hotfix-gate environment
  gh api --method PUT -H "Accept: application/vnd.github+json" \
    "repos/${OWNER}/${REPO}/environments/hotfix-gate" \
    --input - <<EOF >/dev/null
{
  "prevent_self_review": false,
  "reviewers": [{ "type": "User", "id": ${REVIEWER_ID} }]
}
EOF
  echo "  [+] Configured hotfix-gate"

  # 4. Apply the 3 rulesets if not already present
  EXISTING=$(gh api "repos/${OWNER}/${REPO}/rulesets" --jq '.[].name')
  for FILE in "${TEMPLATE_DIR}"/*.json; do
    RULE_NAME=$(jq -r '.name' "$FILE")
    if echo "$EXISTING" | grep -qx "$RULE_NAME"; then
      echo "  [=] Ruleset '${RULE_NAME}' already exists"
    else
      gh api --method POST -H "Accept: application/vnd.github+json" \
        "repos/${OWNER}/${REPO}/rulesets" \
        --input "$FILE" >/dev/null
      echo "  [+] Applied ruleset '${RULE_NAME}'"
    fi
  done
done
