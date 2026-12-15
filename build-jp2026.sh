#!/bin/sh
# Stop if a command fails or a variable is missing.
set -eu
# Resolve relative paths from the project even when launched elsewhere.
cd "$(dirname "$0")"
# Override SDK_VERSION only with a tag that contains an ARM64 target.
version=${SDK_VERSION:-5.0.0.43}
# Check Docker before creating a container.
docker info >/dev/null
# Only the final package needs a writable directory on the host.
mkdir -p RPMS
# Emulate the x86-64 SDK on Apple Silicon. The target CPU is selected below.
docker run --rm --platform linux/amd64 -e VERSION_ID="$version" \
    -v "$PWD:/source:ro" -v "$PWD/RPMS:/output:rw" \
    "coderus/sailfishos-platform-sdk:$version" /bin/bash -lc '
set -eu
# Build in the container so generated files stay out of the source tree.
mkdir -p "$HOME/harbour-batteryoverlay"
cd "$HOME/harbour-batteryoverlay"
# Copy the RPM inputs from the read-only project mount.
cp -R /source/{qml,rpm,src,harbour-batteryoverlay.*} .
# Discard macOS folder metadata only in the temporary copy.
find qml -name .DS_Store -delete
# Use the SDK naming convention unless Scratchbox lists another installed target.
target="SailfishOS-${VERSION_ID}-aarch64"
# Expand the wildcard in Bash because sb2 -L takes a separate argument.
for entry in "$HOME"/.scratchbox2/*aarch64*; do
    [ -d "$entry" ] || continue
    target=${entry##*/}
    break
done
echo "Building with $target"
# Install build dependencies and run the Sailfish RPM build.
mb2 -t "$target" -s rpm/harbour-batteryoverlay.spec build
# Support SDKs that place binaries in architecture subdirectories.
shopt -s globstar
# Export the numbered application RPM and skip debug packages.
cp -v RPMS/**/harbour-batteryoverlay-[0-9]*.aarch64.rpm /output/
'
