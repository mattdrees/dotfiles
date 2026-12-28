# gws-update: install gws from CruGlobal/gws-cli main (no-op if main unchanged)
gws-update() {
  local before after
  before=$(gws --version 2>/dev/null | head -1)
  print "[$(date '+%F %T')] checking CruGlobal/gws-cli main (current: ${before:-none})"
  cargo install --locked --git https://github.com/CruGlobal/gws-cli google-workspace-cli "$@" || return
  after=$(gws --version 2>/dev/null | head -1)
  if [[ "$before" == "$after" ]]; then
    print "up to date: $after"
  else
    print "updated: ${before:-none} -> $after"
  fi
}
