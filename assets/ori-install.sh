#!/usr/bin/env bash
# Installer for the ori CLI.
#
# GENERATED FILE — do not edit by hand.
# Source of truth: tools/install/src/render-install-script/index.ts (+ install-config.ts).
# Regenerate with: bun run install:generate
#
# Usage:
#   curl -fsSL --proto '=https' https://openrouter.ai/labs/ori/install.sh | bash
#
# This installs a standalone ori executable. Bun is not required to install or run ori.
#
# Override install directory:
#   ORI_INSTALL_DIR=/usr/local/bin curl -fsSL --proto '=https' https://openrouter.ai/labs/ori/install.sh | bash

if [ -z "${BASH_VERSION:-}" ]; then
    printf '%s\n' "This installer requires Bash. Run it with: curl -fsSL --proto '=https' https://openrouter.ai/labs/ori/install.sh | bash" >&2
    exit 1
fi

set -eo pipefail

ORI_REPO="OpenRouterLabs/ori-releases"
ORI_CDN="https://openrouter.ai/labs/ori"
ORI_RELEASE_DOWNLOAD_BASE="https://github.com/OpenRouterLabs/ori-releases/releases/latest/download"
ORI_CHECKSUMS_URL="https://github.com/OpenRouterLabs/ori-releases/releases/latest/download/SHA256SUMS"
ORI_VERSION_URL="https://openrouter.ai/labs/ori/version"
ORI_PLATFORM_ASSET_PREFIX="ori"
# Alpha (pre-release) channel: opt in with ORI_CHANNEL=alpha. The alpha
# version pointer lives on the mirror's default branch (raw content), NOT behind
# the https://openrouter.ai/labs/ori proxy, which only serves the non-prerelease "latest".
ORI_ALPHA_VERSION_URL="https://raw.githubusercontent.com/OpenRouterLabs/ori-releases/main/version-alpha"
ORI_CHANNEL="${ORI_CHANNEL:-stable}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
CYAN='\033[0;36m'
NC='\033[0m'

log_info()  { printf '%b[ori]%b %s\n' "$GREEN" "$NC" "$1"; }
log_step()  { printf '%b[ori]%b %s\n' "$CYAN" "$NC" "$1"; }
log_warn()  { printf '%b[ori]%b %s\n' "$YELLOW" "$NC" "$1"; }
log_error() { printf '%b[ori]%b %s\n' "$RED" "$NC" "$1" >&2; }

# --- Helper: curl that rides out transient network failures ---
# -f fail on HTTP errors, -L follow redirects, --proto '=https' https only.
# --retry retries transient failures (timeouts, dropped connections, and HTTP
# 408/429/500/502/503/504) so a flaky CDN or GitHub blip does not abort the
# install on the first hiccup. Callers pass -sS for quiet metadata fetches or
# --progress-bar to show download progress.
download() {
    curl -fL --proto '=https' --retry 5 --retry-delay 1 --retry-connrefused "$@"
}

# --- Helper: detect this machine's release asset ---
detect_linux_libc() {
    if [ "$(uname -s)" != "Linux" ]; then
        echo "gnu"
        return 0
    fi
    local ldd_output
    ldd_output="$(ldd --version 2>&1 || true)"
    if printf '%s\n' "$ldd_output" | grep -qi musl; then
        echo "musl"
    else
        echo "gnu"
    fi
}

detect_platform_asset() {
    local os
    local arch
    local libc
    case "$(uname -s)" in
        Darwin) os="darwin" ;;
        Linux) os="linux" ;;
        MINGW*|MSYS*|CYGWIN*) os="windows" ;;
        *) os="unsupported" ;;
    esac
    case "$(uname -m)" in
        arm64|aarch64) arch="arm64" ;;
        x86_64|amd64) arch="x64" ;;
        *) arch="unsupported" ;;
    esac
    libc="$(detect_linux_libc)"
    case "${os}:${arch}:${libc}" in
        darwin:arm64:*) echo "ori-darwin-arm64"; return 0 ;;
        darwin:x64:*) echo "ori-darwin-x64"; return 0 ;;
        linux:x64:gnu) echo "ori-linux-x64"; return 0 ;;
        linux:arm64:gnu) echo "ori-linux-arm64"; return 0 ;;
        linux:x64:musl) echo "ori-linux-x64-musl"; return 0 ;;
        linux:arm64:musl) echo "ori-linux-arm64-musl"; return 0 ;;
        windows:x64:*) echo "ori-windows-x64.exe"; return 0 ;;
    esac
    ORI_INSTALL_STAGE="unsupported_platform"
    log_error "Unsupported platform: $(uname -s) $(uname -m)"
    echo "" >&2
    echo "Supported assets:" >&2
    echo "  ori-darwin-arm64" >&2
    echo "  ori-darwin-x64" >&2
    echo "  ori-linux-x64" >&2
    echo "  ori-linux-arm64" >&2
    echo "  ori-linux-x64-musl" >&2
    echo "  ori-linux-arm64-musl" >&2
    echo "  ori-windows-x64.exe" >&2
    exit 1
}

ORI_INSTALL_STATUS="failure"
ORI_INSTALL_STAGE="bootstrap"
ORI_INSTALL_VERSION="unknown"
ORI_INSTALL_TELEMETRY_SENT=false

detect_telemetry_os() {
    case "$(uname -s 2>/dev/null || true)" in
        Darwin) echo "darwin" ;;
        *) echo "linux" ;;
    esac
}

detect_telemetry_arch() {
    case "$(uname -m 2>/dev/null || true)" in
        arm64|aarch64) echo "arm64" ;;
        *) echo "x64" ;;
    esac
}

is_truthy_telemetry_flag() {
    case "$(printf '%s' "${1:-}" | tr '[:upper:]' '[:lower:]' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')" in
        ""|0|false) return 1 ;;
        *) return 0 ;;
    esac
}

detect_telemetry_env_kind() {
    case "${ORI_TELEMETRY_ENV_KIND:-}" in
        user|ci|dev) echo "${ORI_TELEMETRY_ENV_KIND}"; return 0 ;;
    esac
    local key
    for key in CI GITHUB_ACTIONS GITLAB_CI BUILDKITE CIRCLECI JENKINS_URL TF_BUILD BITBUCKET_BUILD_NUMBER CODEBUILD_BUILD_ID; do
        if is_truthy_telemetry_flag "${!key:-}"; then
            echo "ci"
            return 0
        fi
    done
    echo "user"
}

detect_telemetry_libc() {
    if [ "$(detect_telemetry_os)" = "darwin" ]; then
        echo "none"
    else
        local libc
        libc="$(detect_linux_libc)"
        if [ "$libc" = "gnu" ]; then
            echo "glibc"
        else
            echo "$libc"
        fi
    fi
}

telemetry_uuid_from_uuidgen() {
    command -v uuidgen &>/dev/null || return 1
    uuidgen | tr '[:upper:]' '[:lower:]'
}

telemetry_uuid_from_proc() {
    [ -r /proc/sys/kernel/random/uuid ] || return 1
    cat /proc/sys/kernel/random/uuid
}

telemetry_uuid_from_urandom() {
    local hex
    hex="$(od -An -N16 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n')" || return 1
    [ "${#hex}" -eq 32 ] || return 1
    printf '%s-%s-4%s-%x%s-%s\n' \
        "${hex:0:8}" "${hex:8:4}" "${hex:13:3}" \
        "$(( (0x${hex:16:1} & 0x3) | 0x8 ))" "${hex:17:3}" "${hex:20:12}"
}

generate_telemetry_uuid() {
    local source
    local uuid
    for source in telemetry_uuid_from_uuidgen telemetry_uuid_from_proc telemetry_uuid_from_urandom; do
        uuid="$("${source}" 2>/dev/null)" || uuid=""
        if [ "${#uuid}" -eq 36 ]; then
            printf '%s\n' "${uuid}"
            return 0
        fi
    done
    local timestamp
    timestamp="$(date +%s 2>/dev/null || echo 0)"
    local random_a="${RANDOM:-0}"
    local random_b="${RANDOM:-0}"
    printf '%08x-%04x-4%03x-8%03x-%012x\n'         "$((timestamp & 0xffffffff))"         "$((random_a & 0xffff))"         "$((random_b & 0x0fff))"         "$((random_a & 0x0fff))"         "$(( ((timestamp << 16) ^ (random_a << 8) ^ random_b) & 0xffffffffffff ))"
}

json_escape_telemetry_value() {
    printf '%s' "$1" | tr -d '\n\r' | sed 's/\\/\\\\/g; s/"/\\\"/g'
}

cleanup_install_tmpdir() {
    [ -n "${tmpdir:-}" ] && [ -d "${tmpdir}" ] && rm -rf "${tmpdir}" || true
}

telemetry_endpoint_host_class() {
    local host="${1#*://}"
    host="${host%%/*}"
    host="${host%%\?*}"
    host="${host%%#*}"
    host="${host#*@}"
    case "${host}" in
        \[*\]) ;;
        \[*\]:*) host="${host%%\]*}]" ;;
        \[*) host="" ;;
        *:*) host="${host%%:*}" ;;
    esac
    case "$(printf '%s' "${host}" | tr '[:upper:]' '[:lower:]')" in
        localhost|127.0.0.1|\[::1\]|*.localhost) echo loopback ;;
        *) echo other ;;
    esac
}

emit_install_telemetry() {
    local exit_code="${1:-1}"
    [ "${ORI_INSTALL_TELEMETRY_SENT}" = true ] && return 0
    ORI_INSTALL_TELEMETRY_SENT=true
    local telemetry_opt="${ORI_TELEMETRY:-}"
    telemetry_opt="${telemetry_opt#"${telemetry_opt%%[![:space:]]*}"}"
    telemetry_opt="${telemetry_opt%"${telemetry_opt##*[![:space:]]}"}"
    case "$(printf '%s' "${telemetry_opt}" | tr '[:upper:]' '[:lower:]')" in
        0 | false) return 0 ;;
    esac
    command -v curl &>/dev/null || return 0

    local status="${ORI_INSTALL_STATUS}"
    local stage="${ORI_INSTALL_STAGE}"
    if [ "${exit_code}" -eq 0 ]; then
        status="success"
    fi
    local os
    local arch
    local libc
    local env_kind
    local event_id
    local install_id
    local session_id
    os="$(detect_telemetry_os)"
    arch="$(detect_telemetry_arch)"
    libc="$(detect_telemetry_libc)"
    env_kind="$(detect_telemetry_env_kind)"
    event_id="$(generate_telemetry_uuid)"
    install_id="$(generate_telemetry_uuid)"
    session_id="$(generate_telemetry_uuid)"
    local version
    local raw_version
    raw_version="$(printf '%s' "${ORI_INSTALL_VERSION}" | tr -cd '[:alnum:].+_-')"
    if [ -z "${raw_version}" ]; then
        raw_version="unknown"
    fi
    version="$(json_escape_telemetry_value "${raw_version}")"
    local channel
    case "${ORI_CHANNEL:-stable}" in
        stable|alpha) channel="${ORI_CHANNEL:-stable}" ;;
        *) channel="unknown" ;;
    esac
    channel="$(json_escape_telemetry_value "${channel}")"
    local stage_json=""
    if [ "${status}" = failure ]; then
        stage_json="$(printf ',"stage":"%s"' "$(json_escape_telemetry_value "${stage}")")"
    fi

    local payload
    payload="$(printf '{"events":[{"event":"ori.install.script","event_id":"%s","schema_version":2,"install_id":"%s","session_id":"%s","ts":"%s","cli_version":"%s","os":"%s","arch":"%s","env_kind":"%s","props":{"install_method":"script","channel":"%s","libc":"%s","status":"%s"%s}}]}'         "${event_id}" "${install_id}" "${session_id}" "$(date -u +%Y-%m-%dT%H:%M:%S.000Z)"         "${version}" "${os}" "${arch}" "${env_kind}" "${channel}" "${libc}" "${status}"         "${stage_json}")"
    local endpoint
    endpoint="${ORI_TELEMETRY_ENDPOINT:-https://openrouter.ai/api/v1/ori/telemetry}"
    case "${endpoint}" in
        https://*)
            curl -fsS --max-time 2 --proto '=https' -X POST                 -H 'Content-Type: application/json' --data "${payload}"                 "${endpoint}" >/dev/null 2>&1 &
            ;;
        http://*)
            if [ "$(telemetry_endpoint_host_class "${endpoint}")" = loopback ]; then
                curl -fsS --max-time 2 --proto '=http' -X POST                     -H 'Content-Type: application/json' --data "${payload}"                     "${endpoint}" >/dev/null 2>&1 &
            fi
            ;;
    esac
    :
}

install_exit_trap() {
    local exit_code="$?"
    cleanup_install_tmpdir
    emit_install_telemetry "${exit_code}"
    return "${exit_code}"
}
trap install_exit_trap EXIT

# --- Helper: does SHA256SUMS list this asset? ---
has_checksum_entry() {
    local checksums="$1"
    local asset="$2"
    [ -n "$(awk -v name="$asset" '$2 == name { print }' "$checksums")" ]
}

# --- Helper: verify SHA256SUMS entries on macOS or Linux ---
verify_download() {
    local checksums="$1"
    local asset="$2"
    local dir="$3"
    local entry
    entry="$(awk -v name="$asset" '$2 == name { print }' "$checksums")"
    if [ -z "$entry" ]; then
        log_error "No checksum entry found for $asset"
        exit 1
    fi
    if command -v sha256sum &>/dev/null; then
        (cd "$dir" && printf '%s\n' "$entry" | sha256sum -c -)
    elif command -v shasum &>/dev/null; then
        (cd "$dir" && printf '%s\n' "$entry" | shasum -a 256 -c -)
    else
        log_error "sha256sum or shasum is required to verify the download"
        exit 1
    fi
}

# --- Helper: check if sudo can authenticate without a password prompt ---
has_passwordless_sudo() {
    [ "$(id -u)" = "0" ] && return 0
    sudo -n true 2>/dev/null && return 0
    if [ -f /etc/pam.d/sudo_local ] && grep -q "pam_tid" /etc/pam.d/sudo_local 2>/dev/null; then
        return 0
    fi
    if [ -f /etc/pam.d/sudo ] && grep -q "pam_tid" /etc/pam.d/sudo 2>/dev/null; then
        return 0
    fi
    return 1
}

# --- Helper: verify a symlink target is safe before overwriting ---
verify_symlink_safe() {
    local target_path="$1"
    if [ ! -e "$target_path" ] && [ ! -L "$target_path" ]; then
        return 0
    fi
    if [ ! -L "$target_path" ]; then
        return 1
    fi
    local link_target
    link_target="$(readlink "$target_path" 2>/dev/null || true)"
    if [ -z "$link_target" ]; then
        return 1
    fi
    case "$link_target" in
        "${HOME}/.local/"*|"/usr/local/"*|"${HOME}/.npm-global/"*)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

# --- Helper: create a symlink only if the existing target is safe ---
safe_ln_sf() {
    local src="$1"
    local dest="$2"
    local use_sudo="${3:-}"
    if ! verify_symlink_safe "$dest"; then
        local existing
        existing="$(readlink "$dest" 2>/dev/null || true)"
        if [ -z "$existing" ]; then
            log_warn "Skipping ${dest}: another installation already owns that path"
        else
            log_warn "Skipping ${dest}: existing symlink points to unexpected location (${existing})"
            log_warn "Remove it manually if you trust the target: rm ${dest}"
        fi
        return 1
    fi
    if [ "$use_sudo" = "sudo" ]; then
        sudo ln -sf "$src" "$dest"
    else
        ln -sf "$src" "$dest"
    fi
}

# --- Helper: symlink bin into /usr/local/bin for immediate use ---
# Echoes "linked" on success so the caller can track availability.
link_bin() {
    local install_dir="$1"
    local bin_file="${2:-ori}"
    local sudo_mode="${3:-}"
    safe_ln_sf "${install_dir}/${bin_file}" /usr/local/bin/ori $sudo_mode 2>/dev/null && echo "linked"
}

# --- Helper: ensure /usr/local/bin has ori (direct write, sudo, or prompt) ---
# Echoes "linked" if a symlink was created.
ensure_usr_local_link() {
    local install_dir="$1"
    local bin_file="${2:-ori}"
    if [ -d /usr/local/bin ] && [ -w /usr/local/bin ]; then
        link_bin "$install_dir" "$bin_file"
    elif has_passwordless_sudo; then
        link_bin "$install_dir" "$bin_file" sudo
    elif command -v sudo &>/dev/null; then
        log_step "Adding ori to /usr/local/bin (may require your password)..." >&2
        link_bin "$install_dir" "$bin_file" sudo
    fi
}

# --- Helper: resolve the rc file for the current shell ('' for fish) ---
resolve_rc_file() {
    case "${SHELL:-/bin/bash}" in
        */zsh)  echo "${HOME}/.zshrc" ;;
        */fish) echo "" ;;
        *)      echo "${HOME}/.bashrc" ;;
    esac
}

# --- Helper: persist a dir on PATH across future sessions ---
patch_rc_path() {
    local dir="$1"
    local rc_file="$2"
    local marker_start="# >>> ori >>>"
    local marker_end="# <<< ori <<<"
    local line="export PATH=\"${dir}:\$PATH\""
    if [ -z "$rc_file" ]; then
        case "${SHELL:-}" in */fish)
            fish -c "fish_add_path \"${dir}\"" 2>/dev/null || true
        ;; esac
        return 0
    fi
    if ! grep -qF "${dir}" "$rc_file" 2>/dev/null; then
        printf '\n%s\n%s\n%s\n' "$marker_start" "$line" "$marker_end" >> "$rc_file"
    fi
    case "${SHELL:-/bin/bash}" in */bash)
        for profile in "${HOME}/.profile" "${HOME}/.bash_profile"; do
            if [ -f "$profile" ] && ! grep -qF "${dir}" "$profile" 2>/dev/null; then
                printf '\n%s\n%s\n%s\n' "$marker_start" "$line" "$marker_end" >> "$profile"
            fi
        done
    ;; esac
}

# --- Helper: print version + the right next-step message ---
report_install_result() {
    local install_dir="$1"
    local bin_file="$2"
    local all_ready="$3"
    echo ""
    ORI_NO_UPDATE_CHECK=1 PATH="${install_dir}:${PATH}" "${install_dir}/${bin_file}" --version
    echo ""
    if [ "$all_ready" = true ]; then
        printf '%b[ori]%b Run %bori%b to get started\n' "$GREEN" "$NC" "$BOLD" "$NC"
    else
        printf '%b[ori]%b To start using ori, run:\n' "$GREEN" "$NC"
        echo ""
        echo "    exec \$SHELL"
        echo ""
    fi
}

# --- Helper: ensure ori works now and in future sessions ---
ensure_in_path() {
    local install_dir="$1"
    local bin_file="${2:-ori}"

    local ori_in_path=false
    if echo "${_ORI_ORIG_PATH}" | tr ':' '\n' | grep -qxF "${install_dir}"; then
        ori_in_path=true
    fi

    local linked=false
    if [ "${ori_in_path}" = false ]; then
        [ "$(ensure_usr_local_link "$install_dir" "$bin_file")" = "linked" ] && linked=true
    fi

    local rc_file
    rc_file="$(resolve_rc_file)"
    [ "${ori_in_path}" = false ] && patch_rc_path "${install_dir}" "$rc_file"

    local all_ready=true
    if [ "${ori_in_path}" = false ] && [ "$linked" = false ]; then
        all_ready=false
    fi
    report_install_result "$install_dir" "$bin_file" "$all_ready"
}

# --- Helper: retarget the release URLs to the opt-in alpha channel ---
resolve_channel() {
    case "${ORI_CHANNEL}" in
        alpha)
            log_step "Resolving alpha (pre-release) channel..."
            local alpha_version
            alpha_version="$(download -sS "${ORI_ALPHA_VERSION_URL}" | tr -d '[:space:]')"
            if [ -z "$alpha_version" ]; then
                log_error "Alpha channel selected but no alpha release is published yet."
                log_error "Pointer was empty: ${ORI_ALPHA_VERSION_URL}"
                exit 1
            fi
            # Release tag format mirrors release-cli.yml: '+' -> '-' (tags forbid '+').
            local tag="cli-${alpha_version//+/-}"
            ORI_RELEASE_DOWNLOAD_BASE="https://github.com/${ORI_REPO}/releases/download/${tag}"
            ORI_CHECKSUMS_URL="${ORI_RELEASE_DOWNLOAD_BASE}/SHA256SUMS"
            ORI_VERSION_URL="${ORI_RELEASE_DOWNLOAD_BASE}/version"
            log_warn "Installing pre-release build ${alpha_version} (alpha channel)."
            ;;
        stable|"")
            : # stable channel — keep the latest-release URLs from the header
            ;;
        *)
            log_error "Unknown ORI_CHANNEL: ${ORI_CHANNEL} (expected 'stable' or 'alpha')"
            exit 1
            ;;
    esac
}

# --- Helper: follow a symlink chain to the file it ends at ---
resolve_real_path() {
    local candidate="$1"
    local hops=0
    while [ -L "$candidate" ] && [ "$hops" -lt 16 ]; do
        local target
        target="$(readlink "$candidate")"
        case "$target" in
            /*) candidate="$target" ;;
            *)  candidate="$(dirname "$candidate")/${target}" ;;
        esac
        hops=$((hops + 1))
    done
    printf '%s\n' "$candidate"
}

# --- Helper: does a path sit inside a package manager's own install tree? ---
# Writing there replaces a file the package manager believes it owns, so its
# next upgrade or uninstall operates on a build it never recorded.
is_package_manager_owned() {
    case "$1" in
        */Cellar/*|*/Caskroom/*|*/mise/installs/*) return 0 ;;
        *) return 1 ;;
    esac
}

# --- Helper: pick the directory a plain re-install should write to ---
# Installing into a different prefix than the ori already on PATH leaves two
# copies and lets the newer one shadow a centrally managed install. A symlink whose
# target carries a version in its name is replaced itself, because a sibling named
# ori would leave the symlink launching the old build.
resolve_default_install_dir() {
    local existing
    existing="$(PATH="${_ORI_ORIG_PATH}" command -v ori 2>/dev/null || true)"
    if [ -n "$existing" ]; then
        local real_path
        real_path="$(resolve_real_path "$existing")"
        if is_package_manager_owned "$real_path"; then
            log_warn "${real_path} belongs to a package manager; installing to ${HOME}/.local/bin instead." >&2
            log_warn "Upgrade that copy through the package manager, or set ORI_INSTALL_DIR to choose a directory yourself." >&2
        elif [ "$(basename "$real_path")" = "ori" ]; then
            dirname "$real_path"
            return 0
        else
            dirname "$existing"
            return 0
        fi
    fi
    printf '%s\n' "${HOME}/.local/bin"
}

# --- Helper: download, verify, and atomically install the CLI binary ---
download_and_install() {
    ORI_INSTALL_STAGE="download"
    resolve_channel
    ORI_INSTALL_STAGE="unsupported_platform"
    local asset
    asset="$(detect_platform_asset)"
    ORI_INSTALL_STAGE="download"
    tmpdir=$(mktemp -d)
    [ -n "$tmpdir" ] || { log_error "mktemp failed to produce a directory path"; exit 1; }

    if [ -n "${ORI_INSTALL_DIR:-}" ]; then
        case "${ORI_INSTALL_DIR}" in
            /*) ;;
            *) log_error "ORI_INSTALL_DIR must be an absolute path"; exit 1 ;;
        esac
        case "${ORI_INSTALL_DIR}" in
            *..*) log_error "ORI_INSTALL_DIR must not contain .. path components"; exit 1 ;;
        esac
    fi
    INSTALL_DIR="${ORI_INSTALL_DIR:-$(resolve_default_install_dir)}"
    mkdir -p "${INSTALL_DIR}" 2>/dev/null || true
    if [ ! -w "${INSTALL_DIR}" ]; then
        log_error "${INSTALL_DIR} is not writable. Install ori through whatever deployed it there, or set ORI_INSTALL_DIR to a directory you own."
        exit 1
    fi

    local checksums="${tmpdir}/SHA256SUMS"
    download -sS "${ORI_CHECKSUMS_URL}" -o "$checksums"
    local compressed_asset="${asset}.gz"
    if command -v gzip &>/dev/null && has_checksum_entry "$checksums" "$compressed_asset"; then
        log_step "Downloading ${compressed_asset}..."
        download --progress-bar "${ORI_RELEASE_DOWNLOAD_BASE}/${compressed_asset}" -o "${tmpdir}/${compressed_asset}"
        ORI_INSTALL_STAGE="checksum"
        verify_download "$checksums" "$compressed_asset" "$tmpdir"
        ORI_INSTALL_STAGE="download"
        gzip -dc "${tmpdir}/${compressed_asset}" > "${tmpdir}/${asset}"
    else
        log_step "Downloading ${asset}..."
        download --progress-bar "${ORI_RELEASE_DOWNLOAD_BASE}/${asset}" -o "${tmpdir}/${asset}"
    fi
    ORI_INSTALL_STAGE="checksum"
    verify_download "$checksums" "$asset" "$tmpdir"

    ORI_INSTALL_STAGE="install"
    local bin_file="ori"
    case "$asset" in
        *.exe) bin_file="ori.exe" ;;
    esac
    local tmp_binary
    tmp_binary="$(mktemp "${INSTALL_DIR}/.ori.tmp.XXXXXX")"
    cp "${tmpdir}/${asset}" "$tmp_binary"
    chmod +x "$tmp_binary"
    mv -f "$tmp_binary" "${INSTALL_DIR}/${bin_file}"

    # Only for the telemetry event below. The installed binary reports its own
    # version, so nothing is written beside it.
    download -sS "${ORI_VERSION_URL}" -o "${tmpdir}/ori.version" >/dev/null 2>&1 || true
    if [ -s "${tmpdir}/ori.version" ]; then
        ORI_INSTALL_VERSION="$(tr -d '[:space:]' < "${tmpdir}/ori.version" | cut -c1-64)"
        [ -n "${ORI_INSTALL_VERSION}" ] || ORI_INSTALL_VERSION="unknown"
    fi

    rm -f "${INSTALL_DIR}/${bin_file}.version"

    log_info "Installed ori to ${INSTALL_DIR}/${bin_file}"
    ensure_in_path "${INSTALL_DIR}" "$bin_file"
    ORI_INSTALL_STATUS="success"
}

_ORI_ORIG_PATH="${PATH}"
export PATH="${HOME}/.local/bin:${PATH}"

download_and_install
