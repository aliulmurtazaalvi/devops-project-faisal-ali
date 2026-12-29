#!/usr/bin/env bash
# scripts/check-secrets.sh — search every commit of every branch for any value
# found in a local .env* file (plain text and base64). Never prints a secret.
set -euo pipefail

found=0
shopt -s nullglob
env_files=(.env .env.*)

if [ ${#env_files[@]} -eq 0 ]; then
  echo "no .env files found"
  exit 1
fi

for f in "${env_files[@]}"; do
  [ "$f" = ".env.example" ] && continue
  while IFS='=' read -r key val; do
    [ -z "${key:-}" ] && continue
    [[ "$key" =~ ^# ]] && continue
    val="${val%$'\r'}"
    [ -z "$val" ] && continue
    b64=$(printf '%s' "$val" | base64 -w0 2>/dev/null || printf '%s' "$val" | base64)
    commits=$(git log --all -S "$val" --pretty=format:%h; git log --all -S "$b64" --pretty=format:%h)
    commits=$(printf '%s\n' "$commits" | sort -u | tr '\n' ' ' | sed 's/ $//')
    if [ -n "$commits" ]; then
      echo "FOUND  $key from $f is in commit(s): $commits"
      found=1
    fi
  done < "$f"
done

if [ "$found" -eq 0 ]; then
  echo "clean: no .env values found in Git history"
  exit 0
else
  exit 1
fi
