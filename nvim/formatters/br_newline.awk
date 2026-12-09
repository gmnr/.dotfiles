function flush(   text, n, segs, s, nw, w, j, line, pre, out) {
  if (!np) return
  if (para !~ /<br[ \t]*\/?>/) { printf "%s", raw; np = 0; raw = ""; return }
  text = para
  gsub(/<br[ \t]*\/?>/, "&\001", text)
  n = split(text, segs, "\001")
  pre = first; out = ""
  for (s = 1; s <= n; s++) {
    gsub(/^[ \t]+|[ \t]+$/, "", segs[s])
    if (segs[s] == "") continue
    nw = split(segs[s], w, /[ \t]+/)
    line = ""
    for (j = 1; j <= nw; j++) {
      if (line != "" && length(pre line " " w[j]) > width) {
        out = out pre line "\n"; pre = cont; line = w[j]
      } else line = (line == "" ? w[j] : line " " w[j])
    }
    out = out pre line "\n"; pre = cont
  }
  printf "%s", out
  np = 0; raw = ""
}
BEGIN { if (!width) width = 80 }
/^[ \t]*(```|~~~)/ { flush(); fence = !fence; print; next }
fence { print; next }
/^[ \t]*$/ || /^[ \t]*[|#>]/ || /^[ \t]*([-*_=][ \t]*)([-*_=][ \t]*)([-*_=][ \t]*)+$/ || /[ \t][ \t]$/ || /\\$/ {
  if (np && $0 !~ /^[ \t]*$/ && $0 !~ /^[ \t]*[|#>]/ && $0 !~ /^[ \t]*([-*_=][ \t]*){3,}$/) { raw = raw $0 "\n"; para = para " " $0; flush(); next }
  flush(); print; next
}
match($0, /^[ \t]*([-*+]|[0-9]+[.)])[ \t]+/) {
  flush()
  first = substr($0, 1, RLENGTH); cont = sprintf("%" RLENGTH "s", "")
  para = substr($0, RLENGTH + 1); raw = $0 "\n"; np = 1; next
}
{
  if (!np) {
    match($0, /^[ \t]*/); first = cont = substr($0, 1, RLENGTH)
    para = substr($0, RLENGTH + 1); raw = $0 "\n"; np = 1
  } else { s = $0; sub(/^[ \t]+/, "", s); para = para " " s; raw = raw $0 "\n" }
}
END { flush() }
