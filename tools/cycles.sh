#!/bin/sh
set -e

#--------------------------------------------------------------------------------------------------
# GPU cycles per frame of one scene: the wall time multiplied by the GPU clock sampled during the
# run. Unlike milliseconds, it does not move when a laptop throttles. NVIDIA only (nvidia-smi).
# See doc/benchmark.md.
#--------------------------------------------------------------------------------------------------

if [ $# -lt 2 ]; then

    echo "Usage: cycles <scene> <runs> [rounds]"
    echo ""
    echo "runs: \"spark\", or a backend and optionally a folder with another MinGW build."
    echo "      The odd rounds go through them in order, the even ones in reverse."
    echo ""
    echo "    cycles large \"spark d3d11 vulkan opengl\" 4"
    echo "    cycles furry \"d3d11 d3d11:build/baseline\""
    echo ""
    echo "Environment: SPARK_DIR for spark, QT_MINGW and MINGW_DIR as for build.sh."

    exit 1
fi

scene="$1"
runs="$2"
rounds="${3:-2}"

root="$(cd "$(dirname "$0")/.." && pwd)"

# NOTE: The same defaults as build.sh.
QT_MINGW="${QT_MINGW:-/c/Qt/6.12.1/mingw_64}"

MINGW_DIR="${MINGW_DIR:-/c/Qt/Tools/mingw1510_64}"

export PATH="$QT_MINGW/bin:$MINGW_DIR/bin:$PATH"

export QT_FORCE_STDERR_LOGGING=1

output="$root/build/bench"

mkdir -p "$output"

options="--repeats 1 --width 1920 --height 1080 --frames 300 --warmup 60 --scene $scene"

bench()
{
    if [ "$1" = "spark" ]; then

        (cd "$root/test/reference" && node bench.mjs --spark "$SPARK_DIR" --angle d3d11 $options \
            --output "$output/cycles.json")
    else
        folder="$root/bin"

        case "$1" in *:*) folder="$root/${1#*:}" ;; esac

        "$folder/splatviewer.exe" --backend "${1%%:*}" --bench "$root/test/bench.json" \
            --fixtures "$root/build/fixtures" $options --output "$output/cycles.json"
    fi
}

measure()
{
    nvidia-smi --query-gpu=clocks.gr,utilization.gpu --format=csv,noheader,nounits -lms 100 \
        > "$output/clock.txt" &

    sampler=$!

    wall=$(bench "$1" 2>&1 | sed -n -E 's/.*splats, (frame|median).*wall ([0-9.]+) ms.*/\2/p')

    kill $sampler

    wait $sampler 2> /dev/null || true

    # NOTE: The idle samples are the loading, not the frames.
    awk -F', *' -v wall="$wall" -v name="$1" '
        $2 >= 85 { clock += $1; count++ }
        END {
            if (count == 0 || wall == "") { print name ": no result"; exit }
            clock /= count
            printf "%-24s %6.2f ms  %5.0f MHz  %6.1f Mcycles\n", name, wall, clock,
                   wall * clock / 1000
        }' "$output/clock.txt"
}

reversed=""

for run in $runs; do reversed="$run $reversed"; done

round=1

while [ $round -le $rounds ]; do

    if [ $((round % 2)) = 1 ]; then order="$runs"; else order="$reversed"; fi

    for run in $order; do measure "$run"; done

    round=$((round + 1))
done
