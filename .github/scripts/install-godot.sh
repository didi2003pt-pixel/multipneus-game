#!/usr/bin/env bash
set -euo pipefail

version=4.7.2
base_url="https://github.com/godotengine/godot-builds/releases/download/$version-stable"
editor="Godot_v$version-stable_linux.x86_64"
templates="Godot_v$version-stable_export_templates.tpz"

cd "$RUNNER_TEMP"
curl --fail --location --retry 3 --silent --show-error -O "$base_url/$editor.zip"
echo "9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65  $editor.zip" | sha512sum -c -
unzip -qo "$editor.zip"
install -D -m 755 "$editor" "$RUNNER_TEMP/bin/godot"
echo "$RUNNER_TEMP/bin" >> "$GITHUB_PATH"

if [[ "${1:-}" == "--templates" ]]; then
    curl --fail --location --retry 3 --silent --show-error -O "$base_url/$templates"
    echo "ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079  $templates" | sha512sum -c -
    template_dir="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$version.stable"
    mkdir -p "$template_dir"
    unzip -qoj "$templates" templates/version.txt 'templates/android_*.apk' \
        'templates/windows_release_x86_64*.exe' \
        -d "$template_dir"
fi
