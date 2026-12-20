#!/usr/bin/env bash
# Runs independently of a developer's local saves. Linux CI uses GNU timeout.
set -euo pipefail
cd "$(dirname "$0")/.."
qa_dir=$(mktemp -d)
trap 'rm -rf "$qa_dir"' EXIT
export XDG_DATA_HOME="$qa_dir/data"
export XDG_CONFIG_HOME="$qa_dir/config"
export XDG_CACHE_HOME="$qa_dir/cache"
engine="${GODOT:-godot}"
run_engine() {
    local phase="$1"
    shift
    local path="$qa_dir/$phase.log"
    if ! timeout 120 "$engine" --headless "$@" >"$path" 2>&1; then
        cat "$path"
        exit 1
    fi
    if grep -E 'SCRIPT ERROR:|ERROR:|^FAIL |LOAD FAILED|instances were leaked' "$path"; then
        cat "$path"
        exit 1
    fi
    grep -E 'COMPLETE|^Passed:' "$path" || true
}
python3 tools/check_content.py
export PE_QA="$qa_dir"
python3 -B ../gateway/test_merchant.py
run_engine import --import
run_engine scan tests/Scan.tscn
grep -Eq 'SCAN COMPLETE .* 0 failures' "$qa_dir/scan.log"
run_engine cuts tests/Recovery.tscn --quit-after 120 -- --cut
run_engine recovery tests/Recovery.tscn --quit-after 120
for phase in cuts recovery; do
    grep -Eq 'RECOVERY COMPLETE .* 0 failed' "$qa_dir/$phase.log"
done
run_engine story --fixed-fps 60 --quit-after 500 -- --journey-test
grep -Eq 'JOURNEY COMPLETE .* 0 failed' "$qa_dir/story.log"
echo "Project Earth validation passed."
