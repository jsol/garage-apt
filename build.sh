#!/bin/sh
# build.sh: fetch the pinned Garage source and build the package in an Ubuntu
# 26.04 container (with docker, else podman), with all its tests and lintian.
# The version is the newest entry of deb/changelog. Output: dist/*.deb.
set -eu
cd "$(dirname "$0")"
version=$(sed -n '1s/^garage (\([^)]*\)).*/\1/p' deb/changelog)
[ -n "$version" ] || { echo "build: no version in deb/changelog" >&2; exit 1; }
./fetch-source.sh
if command -v docker >/dev/null; then build="docker buildx build"; else build="podman build"; fi
$build --platform linux/amd64 -f Dockerfile \
    --build-arg PACKAGE_VERSION="$version" \
    --build-arg BUILD_JOBS="${BUILD_JOBS:-$(nproc)}" \
    --output type=local,dest=dist .
ls -l dist/
