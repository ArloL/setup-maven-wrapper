#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail
shopt -s nullglob

dists="${MAVEN_USER_HOME:-${HOME}/.m2}/wrapper/dists"
if command -v cygpath >/dev/null; then
  dists="$(cygpath --unix "${dists}")"
fi

# A cache entry holds whatever was saved under its key, not only the paths
# this action asks for, and any cache restored earlier in the job can bring
# unpacked distributions along. The wrapper would run those unchecked, so
# every distribution is unpacked again from a zip it has checked, or
# downloaded again where there is no zip:
# - the jar wrapper keeps its zip next to the unpacked distribution
# - the only-script wrapper keeps no zip, and its unpacked distribution is
#   the whole directory
for home in "${dists}"/*/*/; do
  zips=("${home}"*.zip)
  if [ "${#zips[@]}" -gt 0 ]; then
    find "${home}" -mindepth 1 -maxdepth 1 ! -name '*.zip' -exec rm -rf {} +
  else
    rm -rf "${home}"
  fi
done

# On Windows, mvnw.cmd is what builds call, and the only-script mvnw.cmd keeps
# its distribution apart from the one mvnw uses.
run_wrapper() (
  cd "$1"
  if [ "${RUNNER_OS:-}" = "Windows" ] && [ -f mvnw.cmd ]; then
    ./mvnw.cmd --version
  else
    sh mvnw --version
  fi
) </dev/null

pending=()
while IFS= read -r dir; do
  pending+=("${dir}")
done < <(git ls-files -- mvnw '*/mvnw' | xargs -I {} dirname {} | sort -u)
if [ "${#pending[@]}" -eq 0 ]; then
  echo "::error::Found no Maven wrapper (mvnw) in the repository"
  exit 1
fi

for attempt in 1 2 3 4 5; do
  failed=()
  for dir in "${pending[@]}"; do
    echo "::group::${dir}/mvnw (attempt ${attempt})"
    run_wrapper "${dir}" || failed+=("${dir}")
    echo "::endgroup::"
  done
  if [ "${#failed[@]}" -eq 0 ]; then
    break
  fi
  if [ "${attempt}" -eq 5 ]; then
    echo "::error::Could not download the distribution of: ${failed[*]}"
    exit 1
  fi
  pending=("${failed[@]}")
  sleep $((attempt * 10))
done

zips=("${dists}"/*/*/*.zip)
if [ "${#zips[@]}" -gt 0 ]; then
  echo "zips=true" >> "${GITHUB_OUTPUT}"
fi
