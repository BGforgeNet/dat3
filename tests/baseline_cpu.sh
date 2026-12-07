#!/bin/bash

set -xeu -o pipefail

# Run the x86_64 Linux build on qemu's generic x86-64 CPU, which has no SSE4 or
# AVX. CI runners all have AVX2, so a build that needs it would pass every
# native test there and still die with SIGILL on older CPUs. Needs the build to
# have run.

# Work inside tests directory
cd "$(dirname "$0")"

# Load common variables and functions
# shellcheck source=tests/common.sh
source ./common.sh

require_qemu_x86_64

TEST_DIR="test_baseline_cpu"
ARCHIVE="test.dat"

dat3_baseline() {
    qemu-x86_64 -cpu qemu64 "$DAT3" "$@"
}

rm -rf "$TEST_DIR"
mkdir -p "$TEST_DIR/data/sub"
cd "$TEST_DIR"

echo "hello baseline" >data/a.txt
seq 3000 | awk '{print "compressible line"}' >data/sub/text.txt

# The allocator initializes before main, so even --version reaches its code
dat3_baseline --version

# Write an archive and read it back: the tree must come out unchanged
dat3_baseline a -c 9 "$ARCHIVE" data
dat3_baseline x "$ARCHIVE" -o out
diff -r data out/data

# The emulated run and the native one must agree on the same archive
dat3_baseline l "$ARCHIVE" >listing_baseline.txt
"$DAT3" l "$ARCHIVE" >listing_native.txt
diff -u listing_native.txt listing_baseline.txt

# Clean up
cd ..
rm -rf "$TEST_DIR"
