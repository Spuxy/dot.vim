#!/bin/sh
# Starts nvim headless on each sample file (and once without a file) and fails
# if any error or warning shows up. CI helper (.github/workflows/startup.yml),
# not part of the normal setup; nvim installs everything on its own.
#   .github/scripts/check.sh                all samples
#   .github/scripts/check.sh .github/scripts/samples/t.go some/other/file.yaml
# NVIM_CHECK_WAIT=10000 gives slow machines more time (ms, default 6000).
set -u
DIR=$(cd "$(dirname "$0")" && pwd)
OUT=$(mktemp)
trap 'rm -f "$OUT"' EXIT
export NVIM_CHECK_OUT="$OUT"
LSPLOG=$(nvim --headless --clean +'lua io.stdout:write(vim.lsp.log.get_filename())' +qa 2>/dev/null)

[ $# -eq 0 ] && set -- "" "$DIR"/samples/*

fail=0
for f in "$@"; do
  : >"$OUT"
  # lsp.log size before this run; check.lua only reads what is written after it
  NVIM_CHECK_LSPLOG_OFFSET=$(wc -c <"$LSPLOG" 2>/dev/null || echo 0)
  export NVIM_CHECK_LSPLOG_OFFSET
  timeout 90 nvim --headless ${f:+"$f"} "+luafile $DIR/check.lua" >/dev/null 2>&1 </dev/null
  rc=$?
  name=${f:-<no file>}
  if [ "$rc" -eq 0 ]; then
    echo "ok    $name"
  else
    fail=1
    [ "$rc" -eq 124 ] && echo "FAIL  $name (timeout, nvim hung)" || echo "FAIL  $name"
    sed 's/^/      /' "$OUT" | cut -c1-300 | head -20
  fi
done
exit $fail
