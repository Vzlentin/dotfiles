# dot benchmark-shell: measure Fish interactive login startup time.

cmd_benchmark_shell_usage() {
    cat << EOF
USAGE:
    ${SCRIPT_NAME} benchmark-shell [-r NUM]

Measure startup time of 'fish -il -c exit' over multiple runs.

OPTIONS:
    -r, --runs NUM  Number of runs (default: 5)
EOF
}

cmd_benchmark_shell() {
    local runs=5
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -r|--runs)
                if [[ $# -lt 2 || ! "$2" =~ ^[0-9]+$ || "$2" -lt 1 ]]; then
                    __print_error "Option $1 requires a positive integer"
                    return 1
                fi
                runs="$2"
                shift 2
                ;;
            *)
                __print_error "Unknown benchmark-shell option: $1"
                __print_info "Run '${SCRIPT_NAME} benchmark-shell --help' for usage"
                return 1
                ;;
        esac
    done

    if ! __command_exists fish; then
        __print_error "Fish shell is not installed"
        __print_info "Install Fish with: ${SCRIPT_NAME} init --only packages"
        return 1
    fi

    __print_header "Benchmarking Fish startup (${runs} runs of 'fish -il -c exit')"

    local i elapsed total="0" min="" max=""
    for (( i = 1; i <= runs; i++ )); do
        if __command_exists python3; then
            elapsed="$(python3 -c '
import subprocess, time
t0 = time.perf_counter()
subprocess.run(["fish", "-il", "-c", "exit"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
print(f"{(time.perf_counter() - t0) * 1000:.1f}")
')"
        elif __command_exists perl; then
            elapsed="$(perl -MTime::HiRes=time -e '
my $t0 = time();
system("fish -il -c exit >/dev/null 2>&1");
printf "%.1f\n", (time() - $t0) * 1000;
')"
        else
            local started=$SECONDS
            fish -il -c exit >/dev/null 2>&1 || true
            elapsed="$(( (SECONDS - started) * 1000 )).0"
        fi

        printf '  run %d/%d: %6s ms\n' "$i" "$runs" "$elapsed"
        total="$(awk -v a="$total" -v b="$elapsed" 'BEGIN { printf "%.3f", a + b }')"
        if [[ -z "$min" ]] || awk -v a="$elapsed" -v b="$min" 'BEGIN { exit !(a + 0 < b + 0) }'; then
            min="$elapsed"
        fi
        if [[ -z "$max" ]] || awk -v a="$elapsed" -v b="$max" 'BEGIN { exit !(a + 0 > b + 0) }'; then
            max="$elapsed"
        fi
    done

    local avg
    avg="$(awk -v t="$total" -v n="$runs" 'BEGIN { printf "%.1f", t / n }')"
    printf '\n'
    __print_info "Shell: $(fish --version)"
    __print_success "avg: ${avg} ms  min: ${min} ms  max: ${max} ms"
}
