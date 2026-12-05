#!/bin/bash
# Preview home-path replacements in logs and benchmarks. Use --yes to apply.
set -euo pipefail
cd "$(dirname "$0")/.."

apply=0
if (( $# )); then
  if [[ $# != 1 || $1 != --yes ]]; then
    echo "Usage: $0 [--yes]" >&2
    exit 2
  fi
  apply=1
fi
if [[ ${HOME:-} != /* || -z ${HOME//\//} ]]; then
  echo 'HOME must be an absolute path other than root.' >&2
  exit 1
fi
if [[ -L logs || -L bench ]]; then
  echo 'Refusing to follow a symlinked logs or bench directory.' >&2
  exit 1
fi

if (( ! apply )); then echo 'Dry run. Pass --yes to replace matching home paths.'; fi
export LC_ALL=C
shopt -s nullglob
for file in logs/*.log logs/*.md bench/*; do
  [[ -f $file && ! -L $file ]] || continue
  if grep -Fq -e "$HOME" "$file"; then
    if (( apply )); then
      perl -pi -e 's/\Q$ENV{HOME}\E/~/g' -- "$file"
      printf 'Sanitized %s\n' "$file"
    else
      printf 'Would sanitize %s\n' "$file"
    fi
  else
    status=$?
    (( status == 1 )) || exit "$status"
  fi
done
