#!/usr/bin/env bash
# Printers, through CUPS. The first word of an answer is ok, error or off.
#   list                                   printers, the usual one and what waits
#   print PRINTER COPIES SIDES INK PAGES FILE...
#   usual PRINTER    cancel JOB    test PRINTER
#   add NAME ADDRESS    remove NAME        these two may ask for your password
export LC_ALL=C.UTF-8 LANG=C.UTF-8
no() { printf 'error\n%s\n' "$1"; exit 0; }
command -v lpstat > /dev/null || { echo off; exit 0; }
name_ok() { case $1 in '' | -* | *[!A-Za-z0-9_.@+-]*) no "This printer name cannot be used" ;; esac; }
# What CUPS said, on one line.
said() { local t; t=$(printf '%s' "$1" | tr '\n' ' ' | sed 's/^[a-z]*: *//; s/ *$//'); printf '%s' "${t:-$2}"; }

# Changing printers: as you when you may, and otherwise by asking for a password.
admin() {
  local out
  if out=$(setsid -w "$@" < /dev/null 2>&1); then echo ok; return; fi
  if printf '%s' "$out" | grep -qiE 'forbidden|unauthori|password|not authori|not permitted' && command -v pkexec > /dev/null; then
    if out=$(pkexec "$(command -v "$1")" "${@:2}" 2>&1); then echo ok; return; fi
  fi
  no "$(said "$out" "The printer could not be changed")"
}

case $1 in
  list)
    lpstat -r 2>/dev/null | grep -q 'is running' || { echo off; exit 0; }
    echo ok
    # name, kind (permanent, network, temporary), address
    timeout 12 lpstat -l -e 2>/dev/null | awk 'NF { print "P\t" $1 "\t" $2 "\t" $NF }'
    lpstat -d 2>/dev/null | sed -n 's/^system default destination: /D\t/p'
    lpstat -p 2>/dev/null | awk '/^printer / { print "S\t" $2 "\t" ($0 ~ / disabled since /  ? "stopped" : $0 ~ / now printing / ? "printing" : "ready") }'
    lpstat -o 2>/dev/null | awk 'NF > 2 { print "J\t" $1 "\t" $2 "\t" $3 }' ;;
  print)
    printer=$2 copies=$3 sides=$4 ink=$5 pages=$6
    shift 6
    name_ok "$printer"
    case $copies in [1-9] | [1-9][0-9]) ;; *) no "Between 1 and 99 copies" ;; esac
    opts=(-d "$printer" -n "$copies")
    case $sides in both) opts+=(-o sides=two-sided-long-edge) ;; one) opts+=(-o sides=one-sided) ;; esac
    case $ink in grey) opts+=(-o print-color-mode=monochrome) ;; colour) opts+=(-o print-color-mode=color) ;; esac
    if [ -n "$pages" ]; then
      printf '%s' "$pages" | grep -qxE '[0-9]+(-[0-9]+)?(,[0-9]+(-[0-9]+)?)*' || no "Write pages like 1-3,5"
      opts+=(-P "$pages")
    fi
    [ $# -gt 0 ] || no "Choose a file first"
    tmp=$(mktemp -d) || no "There is no room to prepare the file"
    trap 'rm -rf "$tmp"' EXIT
    # Everything is checked before anything is printed.
    ready=() fit=()
    for f in "$@"; do
      case $f in /*) ;; *) no "This file cannot be opened" ;; esac
      short=${f##*/}
      [ -f "$f" ] && [ -r "$f" ] || no "$short cannot be opened"
      scale=
      case $(file -Lb --mime-type -- "$f") in
        application/pdf | application/postscript) ;;
        image/*) scale=fit ;;
        text/*) ;;
        application/vnd.* | application/msword | application/rtf | application/zip)
          command -v soffice > /dev/null || no "$short must be saved as a PDF first, or install LibreOffice"
          d=$tmp/${#ready[@]}
          mkdir "$d"
          timeout 90 soffice "-env:UserInstallation=file://$tmp/office" --headless --convert-to pdf --outdir "$d" -- "$f" > /dev/null 2>&1
          f=$(find "$d" -name '*.pdf' | head -n 1)
          [ -n "$f" ] || no "$short could not be turned into a PDF" ;;
        *) no "$short is not something that can be printed. Save it as a PDF first" ;;
      esac
      ready+=("$f") fit+=("$scale")
    done
    jobs=
    for i in "${!ready[@]}"; do
      name=${ready[i]##*/}
      out=$(lp "${opts[@]}" ${fit[i]:+-o print-scaling=fit} -t "${name:0:80}" "${ready[i]}" 2>&1) || no "$(said "$out" "The printer refused it")"
      jobs="$jobs $(printf '%s' "$out" | sed -n 's/^request id is \([^ ]*\).*/\1/p')"
    done
    printf 'ok\n%s\n' "${jobs# }" ;;
  test)
    name_ok "$2"
    out=$(printf '\n\n    halfmoon\n\n    This is a test page.\n    If you can read this, %s works.\n\n    %s\n' "$2" "$(date '+%Y-%m-%d %H:%M')" | lp -d "$2" -t "Test page" 2>&1) || no "$(said "$out" "The printer refused it")"
    printf 'ok\n%s\n' "$(printf '%s' "$out" | sed -n 's/^request id is \([^ ]*\).*/\1/p')" ;;
  usual) name_ok "$2"; out=$(lpoptions -d "$2" 2>&1 > /dev/null) && echo ok || no "$(said "$out" "It could not be chosen")" ;;
  cancel) name_ok "$2"; out=$(cancel "$2" 2>&1) && echo ok || no "$(said "$out" "It could not be cancelled")" ;;
  add)
    name_ok "$2"
    case $3 in
      ipp://?* | ipps://?* | dnssd://?* | implicitclass://?*) to=$3 ;;
      '' | *[!A-Za-z0-9.:-]* | -*) no "Write the address of the printer, such as 192.168.1.50" ;;
      *) to=ipp://$3/ipp/print ;;
    esac
    case $to in *[[:space:]]*) no "This address cannot be used" ;; esac
    admin lpadmin -p "$2" -E -v "$to" -m everywhere ;;
  remove) name_ok "$2"; admin lpadmin -x "$2" ;;
esac
