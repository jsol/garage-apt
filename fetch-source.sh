#!/bin/sh
# fetch-source.sh: the Garage source of source.conf, into ./source, at
# exactly GARAGE_COMMIT. The repository may be overridden, e.g. with a local
# clone to try a commit that is not pushed yet:
#   GARAGE_REPO_OVERRIDE=~/git/github.com/jsol/garage ./fetch-source.sh
set -eu
cd "$(dirname "$0")"
. ./source.conf
repo=${GARAGE_REPO_OVERRIDE:-$GARAGE_REPO}
rm -rf source
git init -q source
git -C source fetch -q --depth 1 "$repo" "$GARAGE_COMMIT"
git -C source -c advice.detachedHead=false checkout -q FETCH_HEAD
got=$(git -C source rev-parse HEAD)
[ "$got" = "$GARAGE_COMMIT" ] || { echo "fetch-source: got $got, wanted $GARAGE_COMMIT" >&2; exit 1; }
echo "fetch-source: $repo at $got"
