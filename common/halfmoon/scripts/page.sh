#!/usr/bin/env bash
# Fetches one web page for the assistant. First line: html, text or error.
# It only reads the public web, never this computer or the home network.
no() { printf 'error\n%s\n' "$1"; exit 0; }
private() {
  case ${1,,} in
    0.* | 10.* | 127.* | 169.254.* | 192.168.* | 172.1[6-9].* | 172.2[0-9].* | 172.3[01].*) return 0 ;;
    100.6[4-9].* | 100.[7-9][0-9].* | 100.1[01][0-9].* | 100.12[0-7].* | 22[4-9].* | 2[3-5][0-9].*) return 0 ;;
    :: | ::1 | ::ffff:* | 64:ff9b:* | f[cd]* | fe[89a-f]* | ff*) return 0 ;;
  esac
  return 1
}
url=$1
tmp=$(mktemp -d) || no "It could not be fetched"
trap 'rm -rf "$tmp"' EXIT
for _ in 1 2 3 4 5 6; do
  case ${url,,} in http://?* | https://?*) ;; *) no "Only web pages can be read" ;; esac
  host=${url#*://}; host=${host%%[/?#\\]*}; host=${host##*@}
  case $host in *[!A-Za-z0-9.:-]* | '' | *:*:*) no "This address cannot be read" ;; esac
  case $host in *:*) port=${host##*:}; host=${host%:*} ;; *) case ${url,,} in https*) port=443 ;; *) port=80 ;; esac ;; esac
  # The addresses are looked up once, checked, and then used as they are.
  ips=$(getent ahosts "$host" | awk '{ print $1 }' | sort -u)
  [ -n "$ips" ] || no "The site $host was not found"
  for ip in $ips; do private "$ip" && no "Pages on this computer or your own network are not read"; done
  info=$(curl -s --globoff --proto '=http,https' --max-time 15 --max-filesize 8000000 --compressed \
    --resolve "$host:$port:$(printf '%s' "$ips" | sed 's/.*:.*/[&]/' | paste -sd,)" \
    -A 'Mozilla/5.0 (X11; Linux x86_64) halfmoon' -o "$tmp/page" -w '%{http_code}\n%{content_type}\n%{redirect_url}' -- "$url") || no "The page did not answer"
  { read -r code; read -r type; read -r next; } <<< "$info"
  [ -n "$next" ] && { url=$next; continue; }
  [ "$code" = 200 ] || no "The site refused, with code $code"
  set=$(printf '%s' "$type" | sed -n 's/.*charset=["'\'']*\([A-Za-z0-9_-]*\).*/\1/Ip')
  clean() { iconv -c -f "${set:-utf-8}" -t utf-8 2>/dev/null | head -c 1500000 | iconv -c -f utf-8 -t utf-8; }
  case ${type,,} in
    *html* | '') printf 'html\n'; clean < "$tmp/page" ;;
    text/* | *json*) printf 'text\n'; clean < "$tmp/page" ;;
    application/pdf*) printf 'text\n'; pdftotext -l 20 -- "$tmp/page" - 2>/dev/null ;;
    *xml*) # a news feed names its letters in its first line
      [ -n "$set" ] || set=$(head -c 200 "$tmp/page" | sed -n 's/.*encoding=["'\'']\([A-Za-z0-9_-]*\).*/\1/p' | head -n 1)
      printf 'text\n'; clean < "$tmp/page" ;;
    *) no "This is not a page of text" ;;
  esac
  exit 0
done
no "The page keeps sending elsewhere"
