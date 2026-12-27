#!/bin/sh
set -e

#--------------------------------------------------------------------------------------------------
# Bumps the synced Spark version: upstream/spark.pin, SPLAT_SPARK_VERSION and every "vX.Y.Z"
# marker. The last step of a resync, see resync.md.
#--------------------------------------------------------------------------------------------------

if [ $# != 2 ]; then

    echo "Usage: bump <spark checkout> <new tag>"

    exit 1
fi

spark="$1"
ref="$2"

cd "$(dirname "$0")/.."

pin=$(grep '^ref ' upstream/spark.pin | tr -d '\r' | cut -d ' ' -f 2)

old=$(git -C "$spark" rev-parse --verify "$pin^{commit}")
new=$(git -C "$spark" rev-parse --verify "$ref^{commit}")

# NOTE: The dots are escaped for sed and grep.
from=$(echo "${pin#v}" | sed 's/\./\\./g')

# NOTE: -b keeps the line endings on Windows, the other sed do not have it.
case `uname` in
MINGW*|MSYS*|CYGWIN*) binary="-b";;
*)                    binary="";;
esac

# Usage: replace <file> <sed expression>
replace()
{
    sed $binary "$2" "$1" > "$1.bump"

    # NOTE: cat keeps the file mode.
    cat "$1.bump" > "$1"

    rm "$1.bump"
}

replace upstream/spark.pin "s/^tag $from/tag ${ref#v}/; s/$old/$new/"
replace src/Splat.h        "s/\"$from\"/\"${ref#v}\"/"
replace resync.md          "s/$old/$new/"

# NOTE: doc/ is the history, it keeps the versions it was written for.
git grep -l -I "v$from" -- . ':!doc' ':!upstream/generated' ':!src/3rdparty' \
    | while read -r file; do

    replace "$file" "s/v$from/$ref/g"

    echo "$file"
done
