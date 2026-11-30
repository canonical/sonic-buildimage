# For each running container on a SONiC host: every process exe and every file it has mapped (steady-state dynamic evidence).
# Usage: ssh <host> 'sudo bash -s' < vs-maps.sh > vs-maps.txt   (lines: "<container> EXE <exe> <cmdline>" / "<container> MAP <path>")
# Needs: docker and root on the host.
for c in $(docker ps --format '{{.Names}}'); do
  for pid in $(docker top $c -eo pid | tail -n +2); do
    exe=$(readlink /proc/$pid/exe 2>/dev/null)
    echo "$c EXE $exe $(tr '\0' ' ' < /proc/$pid/cmdline 2>/dev/null | cut -c1-120)"
    awk '$6 ~ /^\// {print $6}' /proc/$pid/maps 2>/dev/null | sort -u | sed "s|^|$c MAP |"
  done
done
