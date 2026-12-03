#!/usr/bin/env bash
# Builds the harness stack from origin/main of its checkouts and installs it for Pi:
# harness, workflows and projects with their Pi packages into the npm folder of Pi, and orda with cargo.
# It builds from a copy of origin/main, so the branch and the changes of each checkout stay as they are.
# Steps:
#  1. Export origin/main of harness, workflows and projects. Fail when workflows or projects
#     pins harness by Git to a commit that is not harness origin/main.
#  2. Build and pack each repo.
#  3. Install the tarballs into a copy of the npm folder of Pi, <npm>.next.
#  4. Load the npm: packages of the Pi settings from <npm>.next, with scratch Pi and XDG folders.
#     When an extension fails to load, stop here: <npm>.next stays for a look, and nothing else changes.
#  5. Stop the harness hosts, keep the live folder as <npm>.prev and move <npm>.next in its place.
#     To roll back, move <npm>.prev back. The next command starts the hosts on the new code.
#  6. Build and install orda with cargo.
# Usage: build-stack-locally.sh [--force]   (--force also stops a host that has running work)
# STACK_SRC is the folder of the checkouts, default ~/Dev/stack.
set -euo pipefail

force=0
case "${1:-}" in
  "") ;;
  --force) force=1 ;;
  *) echo "usage: build-stack-locally.sh [--force]" >&2; exit 2 ;;
esac

checkouts="${STACK_SRC:-$HOME/Dev/stack}"
agent_dir="${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}"
npm_dir="$agent_dir/npm"
next_dir="$npm_dir.next"
prev_dir="$npm_dir.prev"
state="${XDG_STATE_HOME:-$HOME/.local/state}/stack-main"
packs="$state/pack"
logs="$state/log"

fail() {
  echo "build-stack-locally: $*" >&2
  exit 1
}

# Runs a command with its output in a log file, and prints the end of the log when it fails.
logged() {
  local log="$logs/$1.log"
  shift
  "$@" >"$log" 2>&1 || { tail -n 30 "$log" >&2; fail "$* failed, see $log"; }
}

# Copies origin/main of the checkout $1 into a clean build folder, and prints `<folder> <short sha>`.
export_main() {
  local checkout="$checkouts/$1" build="$state/src/$1"
  [[ -d $checkout/.git ]] || fail "no checkout at $checkout"
  git -C "$checkout" fetch --quiet origin main
  rm -rf "$build"
  mkdir -p "$build"
  git -C "$checkout" archive origin/main | tar -x -C "$build"
  echo "$build $(git -C "$checkout" rev-parse --short origin/main)"
}

# Packs the npm package of the folder $1 into the pack folder, and prints the path of the tarball.
# The name of the tarball has the commit $2, because npm caches a file: tarball by its path.
pack() {
  local file
  file="$(cd "$1" && npm pack --silent --pack-destination "$packs" "${@:3}" 2>>"$logs/pack.log" | tail -n 1)"
  [[ -f $packs/$file ]] || fail "npm pack gave no tarball in $1, see $logs/pack.log"
  mv "$packs/$file" "$packs/${file%.tgz}-$2.tgz"
  echo "$packs/${file%.tgz}-$2.tgz"
}

# Prints `<pid> <host>` for each harness host that runs from the npm folder of Pi.
running_hosts() {
  local pid args
  while read -r pid args; do
    [[ $args == *"$npm_dir/node_modules/@vzlentin/harness/dist/cli.js"* && $args == *" host" ]] || continue
    args="${args% host}"
    echo "$pid ${args##* }"
  done < <(pgrep -af '@vzlentin/harness/dist/cli\.js' || true)
}

# Fails when the package.json of the folder $1 pins harness by Git to a commit that is not $2.
# A range passes: the overrides replace harness, and the load check finds a range that breaks.
check_pin() {
  local spec
  spec="$(jq -r '[.dependencies, .devDependencies, .peerDependencies, .optionalDependencies]
    | map(.["@vzlentin/harness"] // empty) | first // empty' "$1/package.json")"
  [[ $spec == *"#"* && ${spec##*#} != "$2" ]] || return 0
  fail "$(basename "$1") pins @vzlentin/harness to $spec, but harness origin/main is $2"
}

mkdir -p "$packs" "$logs"
rm -f "$packs"/*.tgz "$logs"/*.log
[[ -f $npm_dir/package.json ]] || fail "no package.json in $npm_dir"

declare -A builds shas
for repo in harness workflows projects; do
  read -r "builds[$repo]" "shas[$repo]" < <(export_main "$repo")
done
harness_main="$(git -C "$checkouts/harness" rev-parse origin/main)"
check_pin "${builds[workflows]}" "$harness_main"
check_pin "${builds[projects]}" "$harness_main"

specs=()
summary=()
for repo in harness workflows projects; do
  build="${builds[$repo]}"
  sha="${shas[$repo]}"
  echo "build $repo $sha"
  logged "$repo-ci" npm --prefix "$build" ci --no-audit --no-fund
  for dir in "$build" "$build/pi"; do
    # The root package builds in its prepack script. The Pi package has only source files.
    if [[ $dir == "$build" ]]; then tarball="$(pack "$dir" "$sha")"; else tarball="$(pack "$dir" "$sha" --ignore-scripts)"; fi
    specs+=("$(tar -xOzf "$tarball" package/package.json | jq -r .name)=file:$tarball")
  done
  summary+=("$repo $sha")
done

if (( ! force )); then
  while read -r pid host; do
    # A busy Pi session is not running work: the session that runs this script is busy.
    tree="$("$npm_dir/node_modules/.bin/harness" --host "$host" tree 2>/dev/null || true)"
    if awk '!/  Pi session  / && /  (running|busy)  / { found = 1 } END { exit !found }' <<<"$tree"; then
      fail "the host $host (pid $pid) has running work: wait for it, or use --force"
    fi
  done < <(running_hosts)
fi

echo "install in $next_dir"
rm -rf "$next_dir"
cp -a "$npm_dir" "$next_dir"
# Each @vzlentin package is an override, so no package takes another copy from the registry.
# A Pi package is also a dependency, which Pi loads.
jq '
  reduce ($ARGS.positional[] | capture("^(?<name>[^=]+)=(?<spec>.*)$")) as $p (.;
    .overrides[$p.name] = $p.spec
    | if $p.name | startswith("@vzlentin/pi-") then .dependencies[$p.name] = $p.spec else . end)
' "$npm_dir/package.json" --args "${specs[@]}" >"$next_dir/package.json"
# A tarball keeps the version of the last release, so npm keeps an installed copy of that version.
# npm also reads the integrity of the hidden lockfile, and then takes the old tarball from its cache.
rm -rf "$next_dir/node_modules/@vzlentin"
for lock in "$next_dir/package-lock.json" "$next_dir/node_modules/.package-lock.json"; do
  [[ -f $lock ]] || continue
  jq '.packages |= with_entries(select(.key | contains("node_modules/@vzlentin/") | not))' "$lock" >"$state/lock.json"
  mv "$state/lock.json" "$lock"
done
logged install npm --prefix "$next_dir" install --legacy-peer-deps --no-audit --no-fund

for spec in "${specs[@]}"; do
  name="${spec%%=*}"
  tarball="${spec#*=file:}"
  rm -rf "$state/check"
  mkdir -p "$state/check"
  tar -xzf "$tarball" -C "$state/check"
  diff -rq -x node_modules "$state/check/package" "$next_dir/node_modules/$name" >/dev/null ||
    fail "$next_dir/node_modules/$name is not the build of main"
done
rm -rf "$state/check"
[[ $(find "$next_dir/node_modules" -path '*/@vzlentin/harness/package.json' | wc -l) -eq 1 ]] ||
  fail "$next_dir has more than one copy of @vzlentin/harness"

# Pi loads the npm packages of a scratch agent folder from the staging folder.
# The scratch XDG folders keep the real harness entries, hosts and stores as they are.
# PI_OFFLINE=1 stops Pi from an install of a package that is not there.
# Pi exits 0 when an extension fails to load, so the check reads stderr.
# Pi also loads the project settings of its working folder, so it runs in the scratch folder.
echo "load the Pi packages from $next_dir"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$scratch/agent" "$scratch/state" "$scratch/config"
ln -s "$next_dir" "$scratch/agent/npm"
jq '{packages: [.packages[]? | select(type == "string" and startswith("npm:"))]}' \
  "$agent_dir/settings.json" >"$scratch/agent/settings.json"
(
  cd "$scratch"
  export PI_OFFLINE=1 PI_CODING_AGENT_DIR="$scratch/agent" XDG_STATE_HOME="$scratch/state" XDG_CONFIG_HOME="$scratch/config"
  logged load pi --list-models
)
if grep 'Failed to load extension' "$logs/load.log" >&2; then
  fail "a Pi package does not load from $next_dir, see $logs/load.log"
fi
rm -rf "$prev_dir"

while read -r pid host; do
  echo "stop the host $host (pid $pid)"
  kill -TERM "$pid" 2>/dev/null || continue
  for _ in $(seq 1 30); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 1
  done
  ! kill -0 "$pid" 2>/dev/null || fail "the host $host (pid $pid) did not stop"
done < <(running_hosts)

mv "$npm_dir" "$prev_dir"
mv "$next_dir" "$npm_dir"
echo "installed in $npm_dir, the old folder is $prev_dir"

if command -v cargo >/dev/null && [[ -d $checkouts/orda/.git ]]; then
  read -r build sha < <(export_main orda)
  echo "build orda $sha"
  CARGO_TARGET_DIR="$state/target" logged orda cargo install --quiet --locked --path "$build"
  summary+=("orda $sha")
else
  echo "skip orda: it needs cargo and $checkouts/orda"
fi

rm -rf "$state/src"

printf '\ninstalled from origin/main:\n'
printf '  %s\n' "${summary[@]}"
echo "Run /reload in each open Pi session."
