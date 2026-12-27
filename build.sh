#!/bin/sh
# Build or check desk with the Cinch seed compiler from vendor/.
#   ./build.sh          build bin/desk
#   ./build.sh check    type-check desk and the tests
#   ./build.sh test     build and run the tests
set -eu
here=$(cd "$(dirname "$0")" && pwd)
cinch_src="$here/vendor/cinch"
if [ ! -d "$cinch_src/build/bootstrap/library-provider" ]; then
  echo "build.sh: no Cinch toolchain in vendor/cinch; see \"Building and running\" in README.md" >&2
  exit 1
fi
# The newest of each, if the toolchain was built more than once.
provider=$(ls -dt "$cinch_src"/build/bootstrap/library-provider/*/ | head -1)
sources=$(ls -dt "$cinch_src"/build/bootstrap/library-sources/*/ 2>/dev/null | head -1)
if [ -z "$sources" ]; then
  echo "build.sh: no library sources in vendor/cinch/build/bootstrap/library-sources" >&2
  exit 1
fi
export CINCH_ROOT="${sources%/}"
export CINCH_BASE="${sources}packages/stdlib"
export CINCH_SHARED_CACHE="$cinch_src/build/shared-cache"
seed="${provider}cinch"
mkdir -p "$here/bin"
cd "$here/src"
case "${1:-build}" in
  check)
    "$seed" check ./main.cinch
    "$seed" check ./test.cinch
    "$seed" check ./test-shell.cinch
    ;;
  test)
    "$seed" build ./test.cinch -o ../bin/desk-test
    "$seed" build ./test-shell.cinch -o ../bin/desk-test-shell
    # A short path: a socket's path may have at most 103 bytes.
    scratch=$(mktemp -d "${TMPDIR:-/tmp}/desk.XXXXXX")
    trap 'rm -rf "$scratch"' EXIT
    failed=0
    ../bin/desk-test || failed=1
    ../bin/desk-test-shell "$scratch" || failed=1
    exit $failed
    ;;
  build) "$seed" build ./main.cinch -o ../bin/desk ;;
  *) echo "usage: build.sh [build|check|test]" >&2; exit 2 ;;
esac
