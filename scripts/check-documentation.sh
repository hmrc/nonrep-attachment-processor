#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../documentation"
status=0
fail() { echo "FAIL: $1"; status=1; }

required=(processor-flowchart.md microservice-dependencies.md)
for f in "${required[@]}"; do
  [[ -f $f ]] || { fail "$f is missing"; continue; }
  expected=1
  [[ $f == processor-flowchart.md ]] && expected=2
  if ! awk -v expected="$expected" '
    /^```/ {
      if (open) {
        if ($0 != "```") invalid=1
        if (mermaid && first) invalid=1
        open=0; mermaid=0
      } else {
        open=1
        mermaid=($0 == "```mermaid")
        if (mermaid) { count++; first=1 }
      }
      next
    }
    mermaid && first && NF {
      if ($0 !~ /^flowchart (TD|TB|LR|RL|BT)$/) invalid=1
      first=0
    }
    END { exit (open || invalid || count != expected || first) }
  ' "$f"; then
    fail "$f must have balanced fences and $expected Mermaid flowchart block(s)"
  fi
  grep -q '^## Implementation references' "$f" || fail "$f lacks Implementation references"
done

if [[ -f processor-flowchart.md ]]; then
  grep -q '^## Error Flows' processor-flowchart.md || fail "processor-flowchart.md lacks Error Flows"
fi
if [[ -f microservice-dependencies.md ]]; then
  grep -q '^flowchart LR$' microservice-dependencies.md || fail "dependency diagram must use flowchart LR"
fi

for f in ./*.md; do
  [[ -f $f ]] || continue
  case "$f" in
    *[A-Z]*) fail "$f must have a lowercase filename" ;;
  esac
  if grep -q '^```mermaid$' "$f"; then
    case "$f" in
      ./microservice-dependencies.md|*-flowchart.md) ;;
      *) fail "$f must end in -flowchart.md" ;;
    esac
  fi
  if grep -nE '[0-9a-fA-F]{64}|sqs\.[a-z0-9-]+\.amazonaws\.com' "$f"; then
    fail "$f contains a digest or AWS SQS endpoint; use symbolic values"
  fi
  while IFS= read -r link; do
    [[ -e ${link%%#*} ]] || fail "$f has a broken link: $link"
  done < <(grep -oE '\]\((\./|\.\./)[^)]+\)' "$f" | sed -E 's/^\]\(//; s/\)$//' || true)
done

for f in ./*.mmd; do
  [[ ! -e $f ]] || fail "$f should be embedded in Markdown instead"
done

if [[ $status -eq 0 ]]; then
  echo "documentation structure checks passed (Mermaid syntax validation is separate)"
fi
exit "$status"
