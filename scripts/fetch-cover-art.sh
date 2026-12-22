#!/usr/bin/env bash
#
# fetch-cover-art.sh <url> <base-path>
#
# Prints the path of the cached cover, <base-path>.<ext>, fetching <url> if none is cached.
# Nothing is printed unless the file is complete. The url comes from whatever media player is
# running, so it must reach this script as an argument, never spliced into shell source.

set -u

url="$1"
base="$2"

for ext in jpg jpeg png gif; do
    if [[ -f "$base.$ext" ]]; then
        echo "$base.$ext"
        exit 0
    fi
done

mkdir -p "$(dirname "$base")" || exit 1
tmpfile="$(mktemp "$base.XXXXXX.tmp")" || exit 1
child=
trap 'rm -f "$tmpfile" "$tmpfile.jpg"' EXIT
trap '[[ -n "$child" ]] && kill "$child" 2>/dev/null; exit 143' TERM

# In the background because bash defers a trap until a foreground child exits, which would keep
# a superseded download alive for curl's whole timeout.
curl -gsSLf --proto '=http,https,file' --max-time 10 -A "Mozilla/5.0" -o "$tmpfile" --url "$url" &
child=$!
wait "$child" || exit 1
child=

case "$(file -b --mime-type "$tmpfile" 2>/dev/null)" in
    image/webp)
        ext=jpg
        # Quickshell doesn't support WebP. Without ImageMagick the file is kept as it is, in
        # case the installed Qt has the plugin.
        if command -v magick >/dev/null 2>&1; then
            magick "webp:$tmpfile" "jpg:$tmpfile.jpg" || exit 1
            mv "$tmpfile.jpg" "$tmpfile" || exit 1
        fi
        ;;
    image/png) ext=png ;;
    image/gif) ext=gif ;;
    *) ext=jpg ;;
esac

mv "$tmpfile" "$base.$ext" || exit 1
echo "$base.$ext"
