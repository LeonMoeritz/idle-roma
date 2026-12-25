#!/usr/bin/env bash
# Lets every city run for a while without a screen. Fails on script errors, on lamp light that does not fit its place, and on what must never happen
# (see `faults` in scripts/dev/simulation.gd): cars that give up, people cutting through a waiting line, trains hitting somebody.
# Run from the root of the repo, after `godot --headless --path . --import`:
#   tools/check_cities.sh [seconds in the city, 120 if left out]
# GODOT=/path/to/godot if it is not called "godot".
set -uo pipefail
godot="${GODOT:-godot}"
seconds="${1:-120}"
logs="$(mktemp -d)"
trap 'rm -rf "$logs"' EXIT

check() {   # name, then the arguments for the game
	local name="$1" log="$logs/$1.log" code=0
	shift
	timeout 300 "$godot" --headless --path . -- shot=none run="$seconds" "$@" > "$log" 2>&1 || code=$?
	# the exit code says nothing about script errors, and without the last line the simulation did not get to its end
	if [ "$code" -ne 0 ] || grep -qE "SCRIPT ERROR|out of bounds|does not fit" "$log" || ! grep -q "^simulated" "$log"; then
		echo "FAILED  $name (exit code $code)"
		tail -n 40 "$log"
		return 1
	fi
	echo "ok      $name: $(grep "^traffic" "$log") $(grep "^lights" "$log")"
}

python3 tools/check_textures.py && python3 tools/check_data.py && timeout 120 "$godot" --headless --path . res://tools/check_items.tscn 2>&1 | grep -E "^(ok|WRONG|FAILED)|SCRIPT ERROR|  at:" | tee "$logs/items" && ! grep -qE "WRONG|FAILED|ERROR" "$logs/items" || exit 1
XDG_DATA_HOME="$logs" timeout 120 "$godot" --headless --path . res://tools/check_rules.tscn 2>&1 | grep -E "^(ok|WRONG|FAILED)|SCRIPT ERROR|  at:" | tee "$logs/rules" && grep -q "^ok" "$logs/rules" && ! grep -qE "WRONG|FAILED|SCRIPT ERROR" "$logs/rules" || exit 1      # (a save of its own, so that nobody's is touched)

jobs=()
for city in rome paris cairo kyoto gastein berlin shanghai; do
	check "$city" city="$city" open=1 look=5 lines=3 transit=4 desks=1 service=3 hotel=3 &
	jobs+=($!)
done
check rush-hour city=paris full=1 &   # five times the cars and everything built, with signs
jobs+=($!)
check rush-hour-lights city=rome full=1 look=5 &     # ... and with lights
jobs+=($!)

failed=0
for job in "${jobs[@]}"; do wait "$job" || failed=1; done
exit "$failed"
