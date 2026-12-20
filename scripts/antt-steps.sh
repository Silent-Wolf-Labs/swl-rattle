#!/usr/bin/env bash
# antt-steps.sh ROOT LOG: checks a small proof with the installed antt and its library, and talks to the language server as an editor would.
set -euo pipefail
root=$1 log=$2 project=$(mktemp -d)
export ANTT_CACHE_DIR=$project/cache
antt=$root/bin/antt
passed() { echo "PASS $*" | tee -a "$log/results"; }
failed() { echo "FAIL $*" | tee -a "$log/results" >&2; exit 1; }
cp -r /antt-fixture/src "$project/src"
chmod -R u+w "$project"
echo "{\"name\": \"fixture\", \"mounts\": {\"std\": \"$root/antt/lib\"}}" > "$project/antt-project.json"
cd "$project"

"$antt" check src/Flip.antt > "$log/antt-valid.log" 2>&1 || { cat "$log/antt-valid.log"; failed "antt refused a valid proof"; }
passed "antt accepts a valid proof"

message() { printf 'Content-Length: %s\r\n\r\n%s' "$(printf %s "$1" | wc -c)" "$1"; }
# diagnostics NAME: opens the file in the language server, and saves what it says.
diagnostics() {
  local text
  text=$(sed ':a;N;$!ba;s/\n/\\n/g' src/Flip.antt) # The file has no quotes or backslashes.
  {
    message "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{\"processId\":null,\"rootUri\":\"file://$project\",\"capabilities\":{}}}"
    message '{"jsonrpc":"2.0","method":"initialized","params":{}}'
    message "{\"jsonrpc\":\"2.0\",\"method\":\"textDocument/didOpen\",\"params\":{\"textDocument\":{\"uri\":\"file://$project/src/Flip.antt\",\"languageId\":\"antt\",\"version\":1,\"text\":\"$text\\n\"}}}"
    sleep "${LSP_SECONDS:-10}"
    message '{"jsonrpc":"2.0","id":2,"method":"shutdown"}'
    message '{"jsonrpc":"2.0","method":"exit"}'
  } | "$antt" lsp > "$log/lsp-$1.log" 2> "$log/lsp-$1.err" || failed "the language server stopped with an error"
  grep -q '"hoverProvider":true' "$log/lsp-$1.log" || failed "the language server didn't start"
}
diagnostics valid
grep -q '"diagnostics":\[\]' "$log/lsp-valid.log" || failed "the language server didn't accept the valid proof"
passed "the language server accepts the valid proof"

sed -i 's/→ y ≡ x$/→ x ≡ x/' src/Flip.antt
status=0; "$antt" check src/Flip.antt > "$log/antt-false.log" 2>&1 || status=$?
if [ $status != 1 ] || ! grep -q 'Flip.antt:4:.*TypeMismatch' "$log/antt-false.log"; then
  cat "$log/antt-false.log"; failed "antt and a false proof: exit $status"
fi
passed "antt refuses a false proof"
diagnostics false
if grep -q '"diagnostics":\[\]' "$log/lsp-false.log" || ! grep -q '"severity":1' "$log/lsp-false.log"; then failed "the language server missed the false proof"; fi
passed "the language server reports the false proof"
