#!/usr/bin/env bash
set -euo pipefail

BLOOD_VERSION="0.0.30"
BLOOD_REPO="anomalyco/blood"
BLOOD_RELEASE_BASE="https://github.com/${BLOOD_REPO}/releases/download/v${BLOOD_VERSION}"

# Official SHA-256 digests from v0.0.30/SHA256SUMS.txt
SHA256_LINUX_X86_64="634709a5df3dcea0b6922ad6d48c426cfe92987f1457c4a13e678ab4915cf1ab"
SHA256_LINUX_ARM64="db755c912a1de54152ba1cb7bebcc0cf7266356416df4f29e650df3bae96a387"
SHA256_MACOS_ARM64="302e8fa1c7cdf15822870f8c4577eb7fd1f4796f06beedba6f545f2ac55007ed"

CHECK_ONLY=0
ASSUME_YES=0

usage() {
  cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Check prerequisites and install Blood ${BLOOD_VERSION} plus a compatible Clang/LLD toolchain.

Options:
  --check      Check dependencies only; do not install anything
  -y, --yes    Install missing dependencies without prompting
  -h, --help   Show this help message and exit
EOF
}

parse_args() {
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --check) CHECK_ONLY=1 ;;
      -y|--yes) ASSUME_YES=1 ;;
      -h|--help) usage; exit 0 ;;
      *)
        echo "error: unknown option '$1'" >&2
        usage >&2
        exit 1
        ;;
    esac
    shift
  done
}

detect_platform() {
  local raw_os raw_arch
  raw_os="$(uname -s)"
  raw_arch="$(uname -m)"

  case "$raw_os" in
    Linux) OS="linux" ;;
    Darwin) OS="darwin" ;;
    *)
      echo "error: unsupported OS '$raw_os' (supported: Linux, macOS)" >&2
      exit 1
      ;;
  esac

  case "$raw_arch" in
    x86_64|amd64) ARCH="x86_64" ;;
    arm64|aarch64) ARCH="arm64" ;;
    *)
      echo "error: unsupported architecture '$raw_arch' (supported: x86_64, arm64)" >&2
      exit 1
      ;;
  esac

  case "${OS}-${ARCH}" in
    linux-x86_64)
      BLOOD_TARBALL="blood-${BLOOD_VERSION}-linux-x86_64.tar.gz"
      BLOOD_SHA256="$SHA256_LINUX_X86_64"
      CLANG_MIN_UPSTREAM=16
      CLANG_MIN_APPLE=0
      ;;
    linux-arm64)
      BLOOD_TARBALL="blood-${BLOOD_VERSION}-linux-arm64.tar.gz"
      BLOOD_SHA256="$SHA256_LINUX_ARM64"
      CLANG_MIN_UPSTREAM=18
      CLANG_MIN_APPLE=0
      ;;
    darwin-arm64)
      BLOOD_TARBALL="blood-${BLOOD_VERSION}-macos-arm64.tar.gz"
      BLOOD_SHA256="$SHA256_MACOS_ARM64"
      CLANG_MIN_UPSTREAM=18
      CLANG_MIN_APPLE=17
      ;;
    *)
      echo "error: no prebuilt Blood ${BLOOD_VERSION} binary for ${OS}-${ARCH}" >&2
      exit 1
      ;;
  esac
}

detect_linux_distro() {
  DISTRO_ID="unknown"
  DISTRO_VERSION_ID=""
  DISTRO_ID_LIKE=""
  if [ "$OS" = "linux" ] && [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    DISTRO_ID="${ID:-unknown}"
    DISTRO_VERSION_ID="${VERSION_ID:-}"
    DISTRO_ID_LIKE="${ID_LIKE:-}"
  fi
}

parse_clang_info() {
  local bin="$1"
  local banner major is_apple=0
  banner="$("$bin" --version 2>/dev/null | head -n 1 || true)"
  [ -n "$banner" ] || return 1

  if echo "$banner" | grep -qi "Apple clang"; then
    is_apple=1
  fi
  major="$(echo "$banner" | sed -nE 's/.*clang version ([0-9]+)\..*/\1/p')"
  [ -n "$major" ] || return 1

  CLANG_BANNER="$banner"
  CLANG_MAJOR="$major"
  CLANG_IS_APPLE="$is_apple"
}

is_clang_compatible() {
  if [ "$CLANG_IS_APPLE" -eq 1 ]; then
    [ "$CLANG_MIN_APPLE" -gt 0 ] && [ "$CLANG_MAJOR" -ge "$CLANG_MIN_APPLE" ]
  else
    [ "$CLANG_MAJOR" -ge "$CLANG_MIN_UPSTREAM" ]
  fi
}

find_compatible_clang() {
  FOUND_CLANG=""
  FOUND_CLANG_BANNER=""
  FOUND_CLANG_NEEDS_ENV=0

  local candidates=()
  if [ -n "${BLOOD_CC:-}" ]; then
    candidates+=("$BLOOD_CC")
  else
    candidates+=(clang clang-21 clang-20 clang-19 clang-18 clang-17 clang-16)
    if [ "$OS" = "darwin" ]; then
      candidates+=(/opt/homebrew/opt/llvm/bin/clang /usr/local/opt/llvm/bin/clang)
    fi
  fi

  local candidate resolved
  for candidate in "${candidates[@]}"; do
    if [ -x "$candidate" ]; then
      resolved="$candidate"
    elif resolved="$(command -v "$candidate" 2>/dev/null)"; then
      :
    else
      continue
    fi

    if parse_clang_info "$resolved" && is_clang_compatible; then
      FOUND_CLANG="$resolved"
      FOUND_CLANG_BANNER="$CLANG_BANNER"
      if [ -z "${BLOOD_CC:-}" ] && [ "${candidate#/}" != "$candidate" ]; then
        FOUND_CLANG_NEEDS_ENV=1
      fi
      return 0
    fi
  done
  return 1
}

find_lld() {
  FOUND_LLD=""
  if [ "$OS" = "darwin" ]; then
    FOUND_LLD="apple-ld (macOS default)"
    return 0
  fi

  local candidate
  for candidate in ld.lld ld.lld-21 ld.lld-20 ld.lld-19 ld.lld-18 ld.lld-17 ld.lld-16 lld; do
    if command -v "$candidate" >/dev/null 2>&1; then
      FOUND_LLD="$(command -v "$candidate")"
      return 0
    fi
  done
  return 1
}

find_blood() {
  FOUND_BLOOD=""
  FOUND_BLOOD_VERSION=""
  local candidate=""
  if command -v blood >/dev/null 2>&1; then
    candidate="$(command -v blood)"
  elif [ -x "${HOME}/.blood/bin/blood" ]; then
    candidate="${HOME}/.blood/bin/blood"
  fi
  [ -n "$candidate" ] || return 1

  local version_out
  version_out="$("$candidate" --version 2>/dev/null | head -n 1 || true)"
  FOUND_BLOOD="$candidate"
  FOUND_BLOOD_VERSION="$(echo "$version_out" | awk '{print $2}')"
  [ "$FOUND_BLOOD_VERSION" = "$BLOOD_VERSION" ]
}

run_with_sudo() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  else
    sudo "$@"
  fi
}

confirm_action() {
  local prompt="$1"
  if [ "$ASSUME_YES" -eq 1 ]; then
    return 0
  fi
  if [ ! -t 0 ]; then
    echo "error: non-interactive shell; re-run with --yes to install automatically" >&2
    return 1
  fi
  local reply
  read -r -p "${prompt} [y/N] " reply
  case "$reply" in
    y|Y|yes|YES) return 0 ;;
    *) return 1 ;;
  esac
}

describe_clang_install() {
  if [ "$OS" = "darwin" ]; then
    echo "xcode-select --install  # or: brew install llvm"
    return
  fi

  case "$DISTRO_ID" in
    amzn)
      echo "sudo dnf install -y clang18 lld18"
      ;;
    debian)
      if [ "$ARCH" = "arm64" ] && [ "${DISTRO_VERSION_ID%%.*}" = "12" ]; then
        echo "sudo apt-get update && sudo apt-get install -y clang-19 lld-19"
      else
        echo "sudo apt-get update && sudo apt-get install -y clang lld"
      fi
      ;;
    ubuntu)
      echo "sudo apt-get update && sudo apt-get install -y clang lld"
      ;;
    fedora)
      echo "sudo dnf install -y clang lld"
      ;;
    arch|manjaro)
      echo "sudo pacman -S --needed --noconfirm clang lld"
      ;;
    *)
      if echo "$DISTRO_ID_LIKE" | grep -q "debian"; then
        echo "sudo apt-get update && sudo apt-get install -y clang lld"
      elif echo "$DISTRO_ID_LIKE" | grep -Eq "fedora|rhel"; then
        echo "sudo dnf install -y clang lld"
      else
        echo "Install Clang ${CLANG_MIN_UPSTREAM}+ and lld using your OS package manager"
      fi
      ;;
  esac
}

install_clang_and_lld() {
  if [ "$OS" = "darwin" ]; then
    echo "Install Xcode Command Line Tools (Apple Clang 17+) or Homebrew LLVM (Clang 18+):"
    echo "  xcode-select --install"
    echo "  brew install llvm"
    return 1
  fi

  case "$DISTRO_ID" in
    amzn)
      run_with_sudo dnf install -y clang18 lld18
      ;;
    debian)
      run_with_sudo apt-get update
      if [ "$ARCH" = "arm64" ] && [ "${DISTRO_VERSION_ID%%.*}" = "12" ]; then
        run_with_sudo apt-get install -y clang-19 lld-19
      else
        run_with_sudo apt-get install -y clang lld
      fi
      ;;
    ubuntu)
      run_with_sudo apt-get update
      run_with_sudo apt-get install -y clang lld
      ;;
    fedora)
      run_with_sudo dnf install -y clang lld
      ;;
    arch|manjaro)
      run_with_sudo pacman -S --needed --noconfirm clang lld
      ;;
    *)
      if echo "$DISTRO_ID_LIKE" | grep -q "debian"; then
        run_with_sudo apt-get update
        run_with_sudo apt-get install -y clang lld
      elif echo "$DISTRO_ID_LIKE" | grep -Eq "fedora|rhel"; then
        run_with_sudo dnf install -y clang lld
      else
        echo "error: automatic install not supported for distro '${DISTRO_ID}'." >&2
        echo "Please install Clang ${CLANG_MIN_UPSTREAM}+ and lld manually." >&2
        return 1
      fi
      ;;
  esac
}

verify_sha256() {
  local file="$1"
  local expected="$2"
  if command -v sha256sum >/dev/null 2>&1; then
    echo "${expected}  ${file}" | sha256sum -c -
  elif command -v shasum >/dev/null 2>&1; then
    echo "${expected}  ${file}" | shasum -a 256 -c -
  else
    echo "error: neither sha256sum nor shasum found for archive verification" >&2
    return 1
  fi
}

install_blood() {
  if [ -n "$FOUND_BLOOD" ] && "$FOUND_BLOOD" toolchain list >/dev/null 2>&1; then
    echo "Installing Blood ${BLOOD_VERSION} via existing blood toolchain manager..."
    "$FOUND_BLOOD" toolchain install "$BLOOD_VERSION"
    "$FOUND_BLOOD" toolchain default "$BLOOD_VERSION"
    return 0
  fi

  local tool_dir blood_root tmp_dir archive blood_bin src_dir
  blood_root="${HOME}/.blood"
  tool_dir="${blood_root}/toolchains/v${BLOOD_VERSION}"
  tmp_dir="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp_dir'" RETURN

  archive="${tmp_dir}/${BLOOD_TARBALL}"
  echo "Downloading ${BLOOD_RELEASE_BASE}/${BLOOD_TARBALL}..."
  curl -fsSL -o "$archive" "${BLOOD_RELEASE_BASE}/${BLOOD_TARBALL}"
  verify_sha256 "$archive" "$BLOOD_SHA256"

  mkdir -p "${tmp_dir}/extract"
  tar -xzf "$archive" -C "${tmp_dir}/extract"
  blood_bin="$(find "${tmp_dir}/extract" -maxdepth 3 -type f -name blood -perm -u+x | head -n 1)"
  if [ -z "$blood_bin" ]; then
    echo "error: blood executable not found inside ${BLOOD_TARBALL}" >&2
    return 1
  fi
  src_dir="$(dirname "$blood_bin")"

  rm -rf "$tool_dir"
  mkdir -p "${blood_root}/bin" "${blood_root}/toolchains"
  cp -a "$src_dir" "$tool_dir"
  printf '%s\n' "$BLOOD_SHA256" > "${tool_dir}/.archive-sha256"
  printf '%s\n' "$BLOOD_REPO" > "${tool_dir}/.source-repo"
  ln -sfn "toolchains/v${BLOOD_VERSION}" "${blood_root}/default"
  ln -sfn "../default/blood" "${blood_root}/bin/blood"
  if [ -x "${tool_dir}/blood-dev" ]; then
    ln -sfn "../default/blood-dev" "${blood_root}/bin/blood-dev"
  fi
  echo "Installed Blood ${BLOOD_VERSION} to ${tool_dir}"
}

check_base_tools() {
  local missing=()
  local tool
  for tool in curl tar; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      missing+=("$tool")
    fi
  done
  if ! command -v sha256sum >/dev/null 2>&1 && ! command -v shasum >/dev/null 2>&1; then
    missing+=("sha256sum/shasum")
  fi
  if [ "${#missing[@]}" -gt 0 ]; then
    echo "[MISS] Required utility tools missing: ${missing[*]}"
    return 1
  fi
  echo "[OK]   Base tools (curl, tar, sha256 checker)"
  return 0
}

main() {
  parse_args "$@"
  detect_platform
  detect_linux_distro

  echo "blood-pdf-recovery setup (target: ${OS}-${ARCH}, Blood ${BLOOD_VERSION})"
  echo

  local need_clang=0 need_blood=0 need_tools=0
  check_base_tools || need_tools=1

  if find_compatible_clang; then
    echo "[OK]   Clang: ${FOUND_CLANG} (${FOUND_CLANG_BANNER})"
  else
    if [ "$OS" = "darwin" ]; then
      echo "[MISS] Clang: requires Apple Clang ${CLANG_MIN_APPLE}+ or upstream Clang ${CLANG_MIN_UPSTREAM}+"
    else
      echo "[MISS] Clang: requires Clang ${CLANG_MIN_UPSTREAM}+"
    fi
    need_clang=1
  fi

  if find_lld; then
    echo "[OK]   Linker: ${FOUND_LLD}"
  else
    echo "[MISS] Linker: lld not found"
    need_clang=1
  fi

  if find_blood; then
    echo "[OK]   Blood: ${FOUND_BLOOD} (${FOUND_BLOOD_VERSION})"
  elif [ -n "$FOUND_BLOOD" ]; then
    echo "[MISS] Blood: found ${FOUND_BLOOD_VERSION:-unknown} at ${FOUND_BLOOD}, expected ${BLOOD_VERSION}"
    need_blood=1
  else
    echo "[MISS] Blood: ${BLOOD_VERSION} not found"
    need_blood=1
  fi

  if [ "$need_tools" -eq 0 ] && [ "$need_clang" -eq 0 ] && [ "$need_blood" -eq 0 ]; then
    echo
    echo "All prerequisites are satisfied."
    if [ "$FOUND_CLANG_NEEDS_ENV" -eq 1 ]; then
      echo "Tip: export BLOOD_CC=${FOUND_CLANG}"
    fi
    if ! command -v blood >/dev/null 2>&1 && [ -x "${HOME}/.blood/bin/blood" ]; then
      echo "Tip: add ~/.blood/bin to your PATH: export PATH=\"\$HOME/.blood/bin:\$PATH\""
    fi
    exit 0
  fi

  if [ "$CHECK_ONLY" -eq 1 ]; then
    echo
    if [ "$need_clang" -eq 1 ]; then
      echo "To install Clang/LLD: $(describe_clang_install)"
    fi
    if [ "$need_blood" -eq 1 ]; then
      echo "To install Blood ${BLOOD_VERSION}: run $(basename "$0") without --check"
    fi
    exit 1
  fi

  if [ "$need_tools" -eq 1 ]; then
    echo
    echo "error: install missing base tools (curl, tar, sha256sum/shasum) and re-run." >&2
    exit 1
  fi

  echo
  if [ "$need_clang" -eq 1 ]; then
    local cmd_hint
    cmd_hint="$(describe_clang_install)"
    if confirm_action "Install Clang/LLD now (${cmd_hint})?"; then
      install_clang_and_lld
      if ! find_compatible_clang || ! find_lld; then
        echo "error: Clang/LLD still missing or below required version after install." >&2
        exit 1
      fi
      echo "[OK]   Clang: ${FOUND_CLANG} (${FOUND_CLANG_BANNER})"
      echo "[OK]   Linker: ${FOUND_LLD}"
    else
      echo "error: Clang/LLD installation cancelled." >&2
      exit 1
    fi
  fi

  if [ "$need_blood" -eq 1 ]; then
    if confirm_action "Install Blood ${BLOOD_VERSION} (SHA-256 verified)?"; then
      install_blood
      if ! find_blood; then
        echo "error: Blood ${BLOOD_VERSION} verification failed after install." >&2
        exit 1
      fi
      echo "[OK]   Blood: ${FOUND_BLOOD} (${FOUND_BLOOD_VERSION})"
    else
      echo "error: Blood installation cancelled." >&2
      exit 1
    fi
  fi

  echo
  echo "Setup complete."
  if [ "$FOUND_CLANG_NEEDS_ENV" -eq 1 ]; then
    echo "Export compiler override:  export BLOOD_CC=\"${FOUND_CLANG}\""
  fi
  if ! command -v blood >/dev/null 2>&1 && [ -x "${HOME}/.blood/bin/blood" ]; then
    echo "Add Blood to PATH:         export PATH=\"\$HOME/.blood/bin:\$PATH\""
  fi
  echo "Verify the project:        blood check && blood test && blood lint && blood build --release -o blood-pdf-recovery"
}

main "$@"
