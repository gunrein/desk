#!/bin/sh
# Build or check desk with the Cinch seed compiler from vendor/.
#   ./build.sh          build bin/desk
#   ./build.sh check    type-check only
#   ./build.sh test     build and run the tests
set -eu
here=$(cd "$(dirname "$0")" && pwd)
cinch_src="$here/vendor/cinch"
provider=$(ls -d "$cinch_src"/build/bootstrap/library-provider/*/ | head -1)
sources=$(ls -d "$cinch_src"/build/bootstrap/library-sources/*/ | head -1)
export CINCH_ROOT="${sources%/}"
export CINCH_BASE="${sources}packages/stdlib"
export CINCH_SHARED_CACHE="$cinch_src/build/shared-cache"
seed="${provider}cinch"
mkdir -p "$here/bin"
cd "$here/src"
case "${1:-build}" in
  check) "$seed" check ./main.cinch ;;
  test)  "$seed" build ./test.cinch -o ../bin/desk-test && ../bin/desk-test ;;
  build) "$seed" build ./main.cinch -o ../bin/desk ;;
  *) echo "usage: build.sh [build|check|test]" >&2; exit 2 ;;
esac
