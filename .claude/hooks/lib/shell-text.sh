#!/usr/bin/env bash
# Text helpers shared by the scripts that inspect a shell command line.
# Sourced, not executed.

# dequote <mode> <text>: prints <text> with its quoted strings handled so that
# patterns can tell a command from words inside a message.
#   drop   every quoted string becomes the placeholder _Q_
#   words  a quoted single word loses its quotes ("main" -> main); a quoted
#          string containing whitespace (a message, a script) becomes _Q_
#   all    quotes are removed and their content kept
# A backslash-escaped separator outside quotes also becomes _Q_. Returns 1
# when a quote is left open, so callers can treat the text as unparsed.
#
# awk does the scan because indexing a string character by character in bash
# is quadratic in a UTF-8 locale, and hooks run under a timeout.
dequote() {
  awk -v mode="$1" '
    { text = text (NR > 1 ? "\n" : "") $0 }
    END {
      squote = "\047"; dquote = "\""; backslash = "\\"
      out = ""; quote = ""; span = ""
      n = length(text)
      for (i = 1; i <= n; i++) {
        c = substr(text, i, 1)
        if (quote == "") {
          if (c == squote || c == dquote) {
            quote = c
            span = ""
          } else if (c == backslash) {
            i++
            c = substr(text, i, 1)
            if (c == ";" || c == "&" || c == "|" || c == "<" || c == ">") out = out "_Q_"
            else out = out c
          } else {
            out = out c
          }
        } else if (c == quote) {
          quote = ""
          if (mode == "all" || (mode == "words" && span !~ /[ \t\n]/)) out = out span
          else out = out "_Q_"
        } else {
          if (c == backslash && quote == dquote) {
            i++
            c = substr(text, i, 1)
          }
          span = span c
        }
      }
      printf "%s", out
      exit (quote != "")
    }
  ' <<<"$2"
}
