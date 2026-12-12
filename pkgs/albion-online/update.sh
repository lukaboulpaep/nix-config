manifest=$(curl --fail --silent --show-error https://live.albiononline.com/autoupdate/manifest.xml)
file=$(xmllint --xpath 'string(//installer/linux/fullinstall/@file)' - <<< "$manifest")
version=${file#launcher-linux-setup-}
if [[ -z "$file" || "$version" == "$file" ]]; then
  echo "Could not find the Linux installer in Albion's update manifest" >&2
  exit 1
fi

source_file=pkgs/albion-online/source.json
if [[ ! -f "$source_file" ]]; then
  echo "Run this from the root of the configuration repository" >&2
  exit 1
fi

current=$(jq --raw-output .version "$source_file")
if [[ "$current" == "$version" ]]; then
  echo "Albion Online launcher is already at $version"
  exit 0
fi

hash=$(nix store prefetch-file --json "https://live.albiononline.com/autoupdate/launcher-linux-setup-$version" | jq --raw-output .hash)
jq --null-input --arg version "$version" --arg hash "$hash" '{ version: $version, hash: $hash }' > "$source_file"
echo "Albion Online launcher: $current -> $version"
