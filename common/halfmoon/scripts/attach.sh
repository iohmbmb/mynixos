#!/usr/bin/env bash
# Reads a dropped file for the assistant. First line: text, cut, image or error.
f=$1
most=24000
no() { printf 'error\n%s\n' "$1"; exit 0; }
words() {
  local all
  all=$(iconv -c -f utf-8 -t utf-8 | head -c $((most + 4000)) | iconv -c -f utf-8 -t utf-8 2>/dev/null)
  [ -n "${all//[[:space:]]/}" ] || no "There is no text in it"
  if [ "${#all}" -gt "$most" ]; then printf 'cut\n%s\n' "${all:0:$most}"; else printf 'text\n%s\n' "$all"; fi
  exit 0
}
[ -d "$f" ] && no "Folders cannot be read, drop the files instead"
[ -f "$f" ] && [ -r "$f" ] || no "This file cannot be opened"
case ${f,,} in
  *.docx | *.odt)
    unzip -p -- "$f" word/document.xml content.xml 2>/dev/null | sed 's/<\/w:p>/\n/g; s/<\/text:p>/\n/g; s/<[^>]*>//g; s/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g' | words
    exit 0 ;;
esac
kind=$(file -Lb --mime-type -- "$f")
case $kind in
  image/png | image/jpeg | image/webp)
    [ "$(stat -Lc %s -- "$f")" -le 20000000 ] || no "This picture is too big"
    printf 'image\n'; base64 -w 0 -- "$f" ;;
  image/svg+xml) words < "$f" ;;
  image/*) no "Only PNG, JPEG and WebP pictures can be read" ;;
  application/pdf) pdftotext -l 40 -- "$f" - 2>/dev/null | words ;;
  *)
    [ "$(file -Lb --mime-encoding -- "$f")" = binary ] && no "This kind of file cannot be read"
    words < "$f" ;;
esac
