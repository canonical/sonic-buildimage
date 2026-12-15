#!/bin/bash
# After deploy.sh: run restart / reload / cold on a switch, then the runtime check and validate.sh for every container.
# Usage: paths-validate.sh <ssh-host|vs> <ctr,ctr,...> [path...]   (default paths: restart reload cold) Prints a summary.
set -u
host=$1 ctrs=$2; shift 2; paths=("${@:-restart reload cold}"); read -r -a paths <<< "${paths[*]}"
if [ "$host" = vs ]; then read -r -a SSH <<< "$($HOME/.cache/rockdeps/tools/vs-vm.sh ssh-prefix)"; else SSH=(ssh "$host"); fi
r() { "${SSH[@]}" "$@" </dev/null 2>/dev/null; }
declare -A trig=([restart]="sudo systemctl reset-failed; sudo systemctl restart ${ctrs//,/ }" [reload]="sudo config reload -y" [cold]="sudo systemctl restart database")
rocks="$(cd ${ROCKDEPS_REPO:-$HOME/repos/sonic-buildimage} && ./build_rocks.sh --list | xargs)"; [ "$host" = vs ] || rocks="$rocks docker-syncd-brcm"
for p in "${paths[@]}"; do
    r "${trig[$p]}" >/dev/null
    sleep 300
    r "sudo nohup /var/tmp/vs_rock_runtime_check.sh $rocks > /var/tmp/check-$p.log 2>&1 &"
    for i in $(seq 120); do r "pgrep -f '^/bin/bash /var/tmp/vs_rock_runtime_check' >/dev/null" || break; sleep 15; done
    echo "$p runtime-check: $(r "grep -m1 ^RESULT /var/tmp/check-$p.log; grep ^FAIL /var/tmp/check-$p.log" | tr '\n' ' ')"
    for c in ${ctrs//,/ }; do echo "$p $c: $(r "sudo bash /var/tmp/validate.sh $c" | grep -E 'FAIL|RESULT' | tr '\n' ' ')"; done
done
