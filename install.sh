#!/bin/sh
# Install Monet from GitHub Releases on Linux or macOS.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/Hexopan-Lab/monet/main/install.sh | sh
#   curl -fsSL https://raw.githubusercontent.com/Hexopan-Lab/monet/main/install.sh | sh -s -- -v 0.0.1 -d ~/.local/bin
#
# Environment variables:
#   MONET_VERSION      Version to install (default: latest release, e.g. 0.0.1 or v0.0.1)
#   MONET_INSTALL_DIR  Directory to install the binary into (default: /usr/local/bin)
set -eu

REPO="Hexopan-Lab/monet"
TMPDIR_INSTALL=""

cleanup() {
    if [ -n "$TMPDIR_INSTALL" ] && [ -d "$TMPDIR_INSTALL" ]; then
        rm -rf "$TMPDIR_INSTALL"
    fi
}
trap cleanup EXIT HUP INT TERM

say() {
    printf '%s\n' "$*"
}

err() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

usage() {
    cat <<EOF
Install Monet (https://github.com/$REPO)

Usage:
  install.sh [-v VERSION] [-d INSTALL_DIR] [-h]

Options:
  -v, --version VERSION   Version to install (default: latest release)
  -d, --dir DIR           Installation directory (default: /usr/local/bin)
  -h, --help              Show this help message

Environment:
  MONET_VERSION           Same as -v
  MONET_INSTALL_DIR       Same as -d
EOF
}

need_cmd() {
    command -v "$1" >/dev/null 2>&1 || err "required command not found: $1"
}

detect_downloader() {
    if command -v curl >/dev/null 2>&1; then
        printf '%s' "curl"
    elif command -v wget >/dev/null 2>&1; then
        printf '%s' "wget"
    else
        err "either curl or wget is required"
    fi
}

download_file() {
    url=$1
    dest=$2
    if [ "$DOWNLOADER" = "curl" ]; then
        curl -fsSL "$url" -o "$dest"
    else
        wget -qO "$dest" "$url"
    fi
}

resolve_latest_tag() {
    latest_url="https://github.com/$REPO/releases/latest"
    tag=""

    if [ "$DOWNLOADER" = "curl" ]; then
        eff=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "$latest_url" 2>/dev/null || true)
        tag=${eff##*/}
        case "$tag" in
            v[0-9]*) printf '%s' "$tag"; return 0 ;;
        esac
        api_json=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null || true)
    else
        loc=$(wget --max-redirect=10 -qSO- --spider "$latest_url" 2>&1 \
            | sed -n 's/^[[:space:]]*[Ll]ocation:[[:space:]]*//p' \
            | tail -n 1 \
            | tr -d '\r' || true)
        tag=${loc##*/}
        case "$tag" in
            v[0-9]*) printf '%s' "$tag"; return 0 ;;
        esac
        api_json=$(wget -qO- "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null || true)
    fi

    tag=$(printf '%s\n' "$api_json" | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
    [ -n "$tag" ] || err "could not determine latest Monet release from GitHub"
    printf '%s' "$tag"
}

detect_os() {
    case "$(uname -s)" in
        Linux)  printf '%s' "linux" ;;
        Darwin) printf '%s' "macos" ;;
        *)      err "unsupported operating system: $(uname -s) (supported: Linux, macOS)" ;;
    esac
}

detect_arch() {
    case "$(uname -m)" in
        x86_64 | amd64)   printf '%s' "x86_64" ;;
        aarch64 | arm64)  printf '%s' "aarch64" ;;
        *)                err "unsupported architecture: $(uname -m) (supported: x86_64, aarch64)" ;;
    esac
}

sha256_file() {
    file=$1
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$file" | awk '{ print $1 }'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$file" | awk '{ print $1 }'
    elif command -v openssl >/dev/null 2>&1; then
        openssl dgst -sha256 "$file" | awk '{ print $NF }'
    else
        return 1
    fi
}

dir_writable() {
    dir=$1
    if [ -d "$dir" ]; then
        [ -w "$dir" ]
        return $?
    fi
    parent=$(dirname "$dir")
    while [ "$parent" != "/" ] && [ ! -d "$parent" ]; do
        parent=$(dirname "$parent")
    done
    [ -w "$parent" ]
}

main() {
    req_version=${MONET_VERSION:-}
    install_dir=${MONET_INSTALL_DIR:-}
    explicit_dir=0
    if [ -n "$install_dir" ]; then
        explicit_dir=1
    fi

    while [ $# -gt 0 ]; do
        case "$1" in
            -v | --version)
                [ $# -ge 2 ] || err "missing value for $1"
                req_version=$2
                shift 2
                ;;
            -d | --dir)
                [ $# -ge 2 ] || err "missing value for $1"
                install_dir=$2
                explicit_dir=1
                shift 2
                ;;
            -h | --help)
                usage
                exit 0
                ;;
            *)
                err "unknown argument: $1 (run with -h for help)"
                ;;
        esac
    done

    need_cmd tar
    need_cmd uname
    DOWNLOADER=$(detect_downloader)

    os=$(detect_os)
    arch=$(detect_arch)

    if [ -n "$req_version" ]; then
        version=${req_version#v}
        tag="v$version"
    else
        tag=$(resolve_latest_tag)
        version=${tag#v}
    fi

    if [ -z "$install_dir" ]; then
        install_dir="/usr/local/bin"
    fi

    use_sudo=""
    if [ "$(id -u)" -ne 0 ] && ! dir_writable "$install_dir"; then
        if command -v sudo >/dev/null 2>&1 && { sudo -n true 2>/dev/null || [ -r /dev/tty ]; }; then
            use_sudo="sudo"
        elif [ "$explicit_dir" -eq 0 ] && [ -n "${HOME:-}" ]; then
            install_dir="$HOME/.local/bin"
        else
            err "cannot write to $install_dir (run as root, install sudo, or pass -d DIR)"
        fi
    fi

    asset="monet-${version}-${os}-${arch}.tar.gz"
    base_url="https://github.com/$REPO/releases/download/$tag"

    TMPDIR_INSTALL=$(mktemp -d)

    say "Downloading Monet $tag ($os/$arch)..."
    download_file "$base_url/$asset" "$TMPDIR_INSTALL/$asset" \
        || err "failed to download $base_url/$asset"

    if download_file "$base_url/SHA256SUMS" "$TMPDIR_INSTALL/SHA256SUMS" 2>/dev/null; then
        expected=$(awk -v f="$asset" '$2 == f { print $1; exit }' "$TMPDIR_INSTALL/SHA256SUMS")
        if [ -n "$expected" ]; then
            if actual=$(sha256_file "$TMPDIR_INSTALL/$asset"); then
                if [ "$actual" != "$expected" ]; then
                    err "SHA256 mismatch for $asset (expected $expected, got $actual)"
                fi
                say "Checksum verified."
            else
                say "Warning: no SHA256 tool found; skipping checksum verification."
            fi
        fi
    fi

    tar -xzf "$TMPDIR_INSTALL/$asset" -C "$TMPDIR_INSTALL" monet
    [ -f "$TMPDIR_INSTALL/monet" ] || err "archive did not contain monet binary"

    tmp_dest="$install_dir/.monet.tmp.$$"
    if [ -n "$use_sudo" ]; then
        say "Installing to $install_dir/monet (using sudo)..."
        sudo mkdir -p "$install_dir"
        sudo cp "$TMPDIR_INSTALL/monet" "$tmp_dest"
        sudo chmod 0755 "$tmp_dest"
        sudo mv -f "$tmp_dest" "$install_dir/monet"
    else
        mkdir -p "$install_dir"
        cp "$TMPDIR_INSTALL/monet" "$tmp_dest"
        chmod 0755 "$tmp_dest"
        mv -f "$tmp_dest" "$install_dir/monet"
    fi

    installed_ver=$("$install_dir/monet" --version 2>/dev/null || printf 'monet %s' "$version")
    say "Installed $installed_ver to $install_dir/monet"

    case ":${PATH:-}:" in
        *":$install_dir:"*) ;;
        *)
            say ""
            say "Note: $install_dir is not in your PATH. Add it with:"
            say "  export PATH=\"$install_dir:\$PATH\""
            ;;
    esac
}

main "$@"
