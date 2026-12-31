#!/usr/bin/env bash
# Replaces the AppRun of the AppImage fastforge built for the current version, and makes the
# portable archive next to it. Run from the repository root: repackage.sh DIST_DIRECTORY
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
dist=${1:?Usage: repackage.sh DIST_DIRECTORY}

# fastforge writes to dist/<pubspec version>/, and dist/ keeps the folders of earlier versions:
# only the one just built is repackaged.
version=$(sed -n 's/^version:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$script_dir/../../../pubspec.yaml")
if [[ -z "$version" ]]; then
    echo "No version in pubspec.yaml" >&2
    exit 1
fi
output_dir="$dist/$version"
if [[ ! -d "$output_dir" ]]; then
    echo "No build output in $output_dir" >&2
    exit 1
fi
output_dir=$(cd -- "$output_dir" && pwd)

# The image is rebuilt for the build machine's CPU. CI publishes it as Hiddify-Linux-<x64|arm64>.AppImage
# (build-linux.yml), with a .zsync next to it: the update information below names that file.
machine=$(uname -m)
case "$machine" in
    x86_64) release_arch=x64 ;;
    aarch64) release_arch=arm64 ;;
    *)
        echo "No release name for CPU $machine" >&2
        exit 1
        ;;
esac
# AppImageUpdate and AppImage managers read it from the image: the newest full GitHub release.
update_info="gh-releases-zsync|Deversam|PanahApp|latest|PanahGozar-Linux-$release_arch.AppImage.zsync"

# PanahGozar.AppImage is this script's own output from an earlier run of the same version.
shopt -s nullglob
images=()
for image in "$output_dir"/*.AppImage; do
    [[ "$(basename -- "$image")" != PanahGozar.AppImage ]] && images+=("$image")
done
if (( ${#images[@]} != 1 )); then
    printf 'Expected one AppImage in %s; found %s.\n' "$output_dir" "${#images[@]}" >&2
    exit 1
fi
input=${images[0]}

stage=$(mktemp -d "$output_dir/.appimage-stage.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT

echo "Extracting $(basename -- "$input")"
# The squashfs starts where the ELF runtime ends: e_shoff + e_shentsize * e_shnum. unsquashfs,
# rather than --appimage-extract, also works for an image of another architecture.
offset=$(python3 -c 'import struct,sys; h=open(sys.argv[1],"rb").read(64); print(struct.unpack_from("<Q",h,0x28)[0] + struct.unpack_from("<H",h,0x3A)[0]*struct.unpack_from("<H",h,0x3C)[0])' "$input")
app_dir="$stage/squashfs-root"
# A new, empty stage: a failed extraction never falls back to an earlier squashfs-root.
unsquashfs -q -n -o "$offset" -d "$app_dir" "$input" > /dev/null

echo "Replacing AppRun"
cp -- "$script_dir/AppRun" "$app_dir/AppRun"
chmod -R a+rX "$app_dir"
chmod a+rx "$app_dir/AppRun"
desktop=$(find "$app_dir" -maxdepth 1 -name '*.desktop' | head -n 1)
if [[ -z "$desktop" ]]; then
    echo "No .desktop file in AppImage" >&2
    exit 1
fi
# The X-AppImage-* keys let AppImage managers name the image and find its updates. The version is
# the app's, without the build number, as in the release tag.
sed "/^\[Desktop Entry\]/a\\
StartupWMClass=cc.cd.panahgozar.app\\
X-AppImage-Name=PanahGozar\\
X-AppImage-Version=${version%%+*}\\
X-AppImage-Arch=$machine\\
X-AppImage-Homepage=https://github.com/Deversam/PanahApp\\
X-AppImage-UpdateURL=https://github.com/Deversam/PanahApp
" "$desktop" > "$stage/panahgozar.desktop"
rm -f -- "$desktop"
mv -f -- "$stage/panahgozar.desktop" "$app_dir/panahgozar.desktop"
# The host's libstdc++, for Arch Linux compatibility.
find "$app_dir/usr/lib" -name 'libstdc++.so.6' -delete

echo "Rebuilding AppImage"
rebuilt="$stage/PanahGozar.AppImage"
# With zsyncmake installed, appimagetool also writes PanahGozar.AppImage.zsync to the current directory.
# It runs in the stage, so that file is removed with it: it names PanahGozar.AppImage, not the published
# file, and CI makes the real one (build-linux.yml).
(cd -- "$stage" && ARCH=$machine appimagetool --no-appstream -u "$update_info" "$app_dir" "$rebuilt" > /dev/null)
test -s "$rebuilt"

echo "Creating portable package"
portable_name=panahgozar-linux-appimage
mkdir -p "$stage/$portable_name/PanahGozar.AppImage.home"
cp -p -- "$rebuilt" "$stage/$portable_name/PanahGozar.AppImage"
tar -czf "$stage/$portable_name.tar.gz" -C "$stage" "$portable_name"

# The input is kept until both the rebuilt image and the portable archive exist.
mv -f -- "$rebuilt" "$output_dir/PanahGozar.AppImage"
mv -f -- "$stage/$portable_name.tar.gz" "$output_dir/$portable_name.tar.gz"
rm -- "$input"
echo "AppImage and portable archive created in $output_dir"
