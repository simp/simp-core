#!/bin/bash
# Prepare a SIMP ISO to be attached to a GitHub Release.
#
# Usage: iso_release_files.sh ISO OUTPUT_DIR
#
# GitHub needs every release file to be smaller than 2 GiB, so a larger ISO is
# split into parts named `<iso>.part1`, `<iso>.part2` and so on.  Files are
# named as GitHub will publish them: it replaces `~` with `.`.
#
# Writes to OUTPUT_DIR, which must be empty or not exist:
#
#   <iso> or <iso>.partN   The ISO, or its parts
#   <iso>.sha256           Checksums of the whole ISO and of each part
#   notes.md               How to download, join and check the files, for the
#                          release notes
#
# ISO_PART_SIZE sets the size limit and the part size in bytes (default
# 2000000000, which leaves some room below 2 GiB).
set -euo pipefail

iso="${1:?Usage: $0 ISO OUTPUT_DIR}"
out="${2:?Usage: $0 ISO OUTPUT_DIR}"
part_size="${ISO_PART_SIZE:-2000000000}"

[ -f "$iso" ] || { echo "ERROR: No such file: '$iso'" >&2; exit 1; }
mkdir -p "$out"
[ -z "$(ls -A "$out")" ] || { echo "ERROR: '$out' is not empty" >&2; exit 1; }

name="$(basename "$iso")"
name="${name//\~/.}"
size="$(stat -Lc %s "$iso")"
sum="$(sha256sum "$iso" | cut -d' ' -f1)"
echo "$sum  $name" > "$out/$name.sha256"

if [ "$size" -le "$part_size" ]; then
  # A hard link when possible, since the ISO is large
  ln -L "$iso" "$out/$name" 2>/dev/null || cp -L "$iso" "$out/$name"
  cat > "$out/notes.md" <<EOF
Download \`$name\` and check it:

\`\`\`
sha256sum -c $name.sha256
\`\`\`
EOF
  exit 0
fi

if [ $(( (size + part_size - 1) / part_size )) -gt 9 ]; then
  echo "ERROR: '$iso' would need more than 9 parts of $part_size bytes" >&2
  exit 1
fi
split -b "$part_size" --numeric-suffixes=1 -a 1 "$iso" "$out/$name.part"
(cd "$out" && sha256sum "$name".part* >> "$name.sha256")
parts=("$out/$name".part*)
# Windows doesn't promise to expand a wildcard in order
windows_parts="$(printf '+%s' "${parts[@]##*/}")"
windows_parts="${windows_parts#+}"

cat > "$out/notes.md" <<EOF
GitHub limits release files to 2 GiB, so the ISO is split into ${#parts[@]} parts. Download all of them and \`$name.sha256\` to one directory, then join the parts and check the result:

\`\`\`
cat $name.part* > $name
sha256sum -c $name.sha256
\`\`\`

On Windows, join them in a Command Prompt with \`copy /b $windows_parts $name\`, and compare the output of \`certutil -hashfile $name SHA256\` with the first line of \`$name.sha256\`.
EOF
