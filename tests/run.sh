#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Tests for nwplay. No game needed: a fake nwmain-linux and fixture profiles are
# built in a temp directory. Run with `make test` or `bash tests/run.sh`.

set -u
NP="$(cd "$(dirname "$0")/.." && pwd)/bin/nwplay"
T=$(mktemp -d)
trap '[[ -n $T && -d $T ]] && rm -rf -- "$T"' EXIT

pass=0 fail=0
ok()   { pass=$((pass + 1)); }
bad()  { fail=$((fail + 1)); printf 'FAIL: %s\n      %s\n' "$1" "$2"; }
eq()   { if [[ $2 == "$3" ]]; then ok; else bad "$1" "got [$2], want [$3]"; fi; }
has()  { if [[ $2 == *"$3"* ]]; then ok; else bad "$1" "[$3] not in: $2"; fi; }
lacks(){ if [[ $2 != *"$3"* ]]; then ok; else bad "$1" "[$3] unexpectedly in: $2"; fi; }

# Run nwplay; sets $out (stdout), $err (stderr), $rc.
run() { out=$("$NP" "$@" 2>"$T/err"); rc=$?; err=$(<"$T/err"); }

# --- fixtures ---------------------------------------------------------------
mkprofile() {  # <share dir> <dir name> [HD0 override]
  mkdir -p "$1/$2"; printf '[Alias]\nHD0=%s\n' "${3:-$1/$2}" > "$1/$2/nwn.ini"
}
S=$T/share
mkprofile "$S" "Neverwinter Nights"; mkprofile "$S" nwn-gog; mkprofile "$S" nwn-google
mkprofile "$S" nwn-gog.bak; mkdir -p "$S/other"          # a backup, and a dir without nwn.ini
mkprofile "$T/clash" a; mkprofile "$T/clash" b "$T/clash/a/"   # b shares a's directory

mkdir -p "$T/nwn/bin/linux-x86"
cat > "$T/nwn/bin/linux-x86/nwmain-linux" <<'EOF'
#!/bin/bash
c=; pw=; dm=0
for ((i=1;i<=$#;i++)); do
  [[ ${!i} == +connect ]] && c=${@:i+1:1}
  [[ ${!i} == +password ]] && pw=${@:i+1:1}
  [[ ${!i} == -dmc ]] && dm=1
done
echo "client ppid=$PPID stdin=$(readlink /proc/self/fd/0) conn=$c pw=[$pw] dm=$dm envpw=$(env | grep -c '^NWPLAY_\(DM_\)\?PASSWORD=')"
[[ -n ${FAKE_SLEEP:-} ]] && sleep "$FAKE_SLEEP"
exit "${FAKE_EXIT:-0}"
EOF
chmod +x "$T/nwn/bin/linux-x86/nwmain-linux"

cat > "$T/config" <<EOF
NWN_DIR="$T/nwn"
ALIAS[1]=default
ALIAS[2]=nwn-gog
ALIAS[3]=nwn-google
SERVER_ORDER=(local staging prod)
SERVER_HOST[local]=localhost
SERVER_PLAYER_PASS[local]=localpw
SERVER_HOST[staging]=bop-test.hackeriet.no
SERVER_PLAYER_PASS[staging]=stagepw
SERVER_DM_PASS[staging]=stagedm
SERVER_HOST[prod]=bop.hackeriet.no
SERVER_PLAYER_PASS[prod]="cmd:echo abc | tr a-c x-z"
EOF
export XDG_DATA_HOME=$S NWPLAY_CONFIG=$T/config
unset NWPLAY_PASSWORD NWPLAY_DM_PASSWORD

# --- basics -----------------------------------------------------------------
run -V;             if [[ $out =~ ^nwplay\ [0-9]+\.[0-9]+\.[0-9]+$ ]]; then ok; else bad "version" "$out"; fi
run -h;             has "help" "$out" "--wait"
run --nope;         eq "unknown option rc" "$rc" 2
run -u nope -n;     eq "unknown profile rc" "$rc" 2
run -s stagng -n;   eq "unknown server rc" "$rc" 2
run -l
has   "list: default"      "$out" "default"
has   "list: discovered"   "$out" "nwn-gog "
lacks "list: backup skipped" "$out" "nwn-gog.bak"
lacks "list: no nwn.ini skipped" "$out" "other"
has   "list: aliases"      "$out" "2              -> nwn-gog"

# --- profiles ---------------------------------------------------------------
run -n -u 1,2
has "comma list + alias: default" "$out" "default [player]"
has "comma list + alias: gog"     "$out" "nwn-gog [player]"
run -n -u 2,,2;  eq "duplicates launch once" "$(grep -c nwn-gog <<<"$out")" 1
run -n --all --dm-user 2
has   "dm-user is DM"        "$out" "nwn-gog [dm]: (cd"
has   "dm-user gets -dmc"    "$(grep 'nwn-gog \[dm\]' <<<"$out")" "-dmc"
has   "others are players"   "$out" "nwn-google [player]"
run -n -s staging -u 1;  has "dry run masks password" "$out" '\*\*\*\*'
lacks "dry run hides password" "$out" "stagepw"

# --- shared directory check -------------------------------------------------
XDG_DATA_HOME=$T/clash run -n -u a,b
eq  "shared dir refused rc" "$rc" 2
has "shared dir names both" "$err" "'a' and 'b'"
XDG_DATA_HOME=$T/clash run -n -u a,b --force;  eq "--force launches" "$rc" 0
XDG_DATA_HOME=$T/clash run -n -u b;            eq "single bad profile launches" "$rc" 0
has "single bad profile warns" "$err" "HD0"

# --- servers and addresses --------------------------------------------------
run --wait -u 1 -s staging;                         has "named server password" "$out" "pw=[stagepw]"
run --wait -u 1 -s bop-test.hackeriet.no:5122
has "address connects there"        "$out" "conn=bop-test.hackeriet.no:5122"
has "address reuses host password"  "$out" "pw=[stagepw]"
has "address says so on stderr"     "$err" "matches server 'staging'"
run --wait -u 1 -s BOP-TEST.hackeriet.no;           has "host match ignores case" "$out" "pw=[stagepw]"
run --wait -u 1 -s other.example.com:5121;          has "unknown host: no password" "$out" "pw=[]"
run --wait -u 1 -s localhost;                       has "known host without dot works" "$out" "pw=[localpw]"
run -n -u 1 -s locahost;                            eq "typo is not a host" "$rc" 2
for bad in host.example.com:0 host.example.com:70000 host.example.com: "bad host.com"; do
  run -n -u 1 -s "$bad";                            eq "rejects '$bad'" "$rc" 2
done

# --- passwords --------------------------------------------------------------
run --wait -u 1 -s prod;                            has "cmd: password with a pipe" "$out" "pw=[xyz]"
NWPLAY_PASSWORD=boot run --wait -u 1 -s staging
has "env override wins"            "$out" "pw=[boot]"
has "env override not inherited"   "$out" "envpw=0"
NWPLAY_PASSWORD='' run --wait -u 1 -s staging;        has "empty override counts" "$out" "pw=[]"
NWPLAY_DM_PASSWORD=dmboot run --wait -u 1 --dm-user 1 -s staging
has "DM env override" "$out" "pw=[dmboot]"
run --wait -u 1 --dm-user 1 -s staging;             has "DM config password" "$out" "pw=[stagedm]"

# --- --wait -----------------------------------------------------------------
out=$(bash -c 'echo outer=$$; "$0" --wait -u 1 -s local; true' "$NP" 2>/dev/null)
outer=$(grep -o 'outer=[0-9]*' <<<"$out" | cut -d= -f2); ppid=$(grep -o 'ppid=[0-9]*' <<<"$out" | cut -d= -f2)
eq "single client is exec'd (direct child)" "$ppid" "$outer"
FAKE_EXIT=7 run --wait -u 1 -s local;  eq "client exit code passes through" "$rc" 7
run --wait -u 1 -s local
eq  "stdout is only the client's line" "$(wc -l <<<"$out")" 1
has "launch line goes to stderr"       "$err" "Launching player client 'default'"
eq  "launch line printed once"         "$(grep -c Launching <<<"$err")" 1
out=$(echo hi | "$NP" --wait -u 1 -s local 2>/dev/null);   has "stdin kept (single)" "$out" "stdin=pipe"
out=$(echo hi | "$NP" --wait -u 1,2 -s local 2>/dev/null)
eq  "stdin kept (several), both clients ran" "$(grep -c 'stdin=pipe' <<<"$out")" 2
FAKE_EXIT=3 run --wait -u 1,2 -s local;  eq "several: first non-zero exit code" "$rc" 3
start=$(date +%s%N); FAKE_SLEEP=1 "$NP" -u 1,2 -s local >/dev/null 2>&1; ms=$(( ($(date +%s%N) - start) / 1000000 ))
if (( ms < 800 )); then ok; else bad "without --wait it returns at once" "took ${ms}ms"; fi
sleep 1.2
FAKE_SLEEP=5 "$NP" --wait -u 1,2 -s local >/dev/null 2>&1 & np=$!
sleep 0.5; kill -TERM "$np"; wait "$np" 2>/dev/null; rc=$?
eq "SIGTERM: nwplay exits 143" "$rc" 143
eq "SIGTERM: no client left"   "$(pgrep -fc "$T/nwn/bin/linux-x86/nwmain-linux")" 0

printf '%d passed, %d failed\n' "$pass" "$fail"
((fail == 0))
