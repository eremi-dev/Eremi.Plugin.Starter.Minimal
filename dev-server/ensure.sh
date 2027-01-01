#!/bin/sh
# Makes sure the Eremi test server runs on this computer (Linux or macOS), so an online workspace runs this plugin's
# server half. On Windows use dev-server/ensure.ps1.
#
# The test server is the development edition of the Eremi server. It is never a real server:
#   - only this computer reaches it (127.0.0.1, port 6100 unless EREMI_DEV_SERVER_PORT says otherwise);
#   - it needs no licence key: root and 3 test persons;
#   - it keeps its own database, which a real Eremi server never opens (and it never opens a real server's);
#   - it loads the server half of this plugin straight from the build output under this repository's Plugin folder.
#
# Every run does only what is missing - running it twice changes nothing:
#   1. asks the installed test server how it is (its installer's --check);
#   2. not installed: tells what would happen and ASKS before anything is installed; then downloads the Eremi server for
#      this computer, checks it against Eremi's signed checksums (no valid signature, no install) and runs its
#      installer with --dev (Linux: a systemd service, sudo; macOS: a launchd agent of your account, no sudo);
#   3. installed but stopped: starts it;
#   4. waits until it answers as a test server and prints the address and how to connect Eremi to it.
#
# PLUGIN-BRIEF.md (section "Testing online") is read for whether setting up may happen without asking ("Set up
# automatically: allowed"). That brief is committed and travels to everyone who clones the repository, so "allowed"
# counts only after you confirmed it once in this terminal for this repository on this computer (kept in
# ${XDG_CONFIG_HOME:-~/.config}/eremi/dev-server/setup-allowed, outside the repository; --ask-first takes it back).
# Even then this script prints what it does before it does it.
#
# Usage: sh dev-server/ensure.sh [options]
#   --yes           set up without asking, this once (prints every step all the same)
#   --ask-first     forget the confirmation of "Set up automatically: allowed" for this repository on this computer;
#                   changes nothing else and ends
#   --check-only    only report; change nothing
#   --before-build  stop the test server if it runs this repository's plugins (before a build); never asks, ends with 0
#   --start-eremi   stop the test server, build, make sure it runs the new build, then start Eremi with the plugin
#   --port <n>      the test server's port (default: EREMI_DEV_SERVER_PORT, else the installed one, else 6100)
#   --channel <c>   stable (default) or beta - the Eremi server to download; take the one that matches your Eremi app
#   --version <v>   a fixed Eremi server version to download (default: the newest of the channel)
#
# Exit codes: 0 = the test server is ready (or you chose to go on without it), 1 = failed or cancelled, 2 = wrong
# options. With --check-only: the installer's codes (0 ready, 10 not installed, 11 PostgreSQL missing or stopped,
# 12 not answering, 13 something else uses the port) and 15 = it runs, but loads the plugins of another folder.
set -u

DEFAULT_PORT=6100
DOWNLOAD_BASE="${EREMI_DIST_URL:-https://pub-0167821e7c8746e2aecaf9e883bbcce7.r2.dev}"
DOWNLOAD_BASE="${DOWNLOAD_BASE%/}"

SCRIPT_DIR="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd -P)"
REPO_ROOT="$(dirname -- "$SCRIPT_DIR")"
PLUGINS_ROOT="$REPO_ROOT/Plugin"
BRIEF="$REPO_ROOT/PLUGIN-BRIEF.md"
WORK_DIR=''

MODE='ensure'
YES=0
PORT=''
CHANNEL='stable'
VERSION=''

say() { printf '%s\n' "$*"; }
line() { printf '    %s\n' "$*"; }
step() { printf '==> %s\n' "$*"; }
warn() { printf 'test server: %s\n' "$*" >&2; }
finish() { # finish <code> [message]
  [ -z "${2:-}" ] || printf 'test server: %s\n' "$2" >&2
  [ -z "$WORK_DIR" ] || rm -rf "$WORK_DIR"
  exit "$1"
}
trap '[ -z "$WORK_DIR" ] || rm -rf "$WORK_DIR"' EXIT
trap 'exit 130' INT

while [ $# -gt 0 ]; do
  case "$1" in
    --yes) YES=1; shift ;;
    --check-only) [ "$MODE" = 'ensure' ] || finish 2 "$1 cannot be combined with --$MODE."; MODE='check-only'; shift ;;
    --before-build) [ "$MODE" = 'ensure' ] || finish 2 "$1 cannot be combined with --$MODE."; MODE='before-build'; shift ;;
    --start-eremi) [ "$MODE" = 'ensure' ] || finish 2 "$1 cannot be combined with --$MODE."; MODE='start-eremi'; shift ;;
    --ask-first) [ "$MODE" = 'ensure' ] || finish 2 "$1 cannot be combined with --$MODE."; MODE='ask-first'; shift ;;
    --port) [ $# -ge 2 ] || finish 2 '--port needs a value.'; PORT="$2"; shift 2 ;;
    --channel) [ $# -ge 2 ] || finish 2 '--channel needs a value.'; CHANNEL="$2"; shift 2 ;;
    --version) [ $# -ge 2 ] || finish 2 '--version needs a value.'; VERSION="$2"; shift 2 ;;
    -h|--help) sed -n '2,/^set -u/p' "$0" | sed -e '/^set -u/d' -e 's/^# \{0,1\}//'; exit 0 ;;
    *) finish 2 "unknown option '$1' (see --help)." ;;
  esac
done
case "$CHANNEL" in stable|beta) ;; *) finish 2 "--channel is stable or beta, not '$CHANNEL'." ;; esac

# -- This computer -----------------------------------------------------------------------------------------------------
case "$(uname -s)" in
  Darwin)
    OS='macos'
    INSTALLED="$HOME/Library/Application Support/EremiDevServer/install.sh"
    case "$(uname -m)" in
      arm64) RID='osx-arm64' ;;
      # An x64 shell on Apple silicon (Rosetta) still gets the arm64 server, like the installer does.
      x86_64) if [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || echo 0)" = '1' ]; then RID='osx-arm64'; else RID='osx-x64'; fi ;;
      *) RID='' ;;
    esac ;;
  Linux)
    OS='linux'
    INSTALLED='/opt/eremi-dev/install.sh'
    case "$(uname -m)" in
      x86_64|amd64) RID='linux-x64' ;;
      aarch64|arm64) RID='linux-arm64' ;;
      *) RID='' ;;
    esac ;;
  *) finish 2 'this script is for Linux and macOS - on Windows run dev-server\ensure.ps1.' ;;
esac

[ -d "$PLUGINS_ROOT" ] || finish 2 "the plugin folder $PLUGINS_ROOT is missing."
# The installer records the resolved path; compare like with like.
PLUGINS_ROOT="$(CDPATH='' cd -- "$PLUGINS_ROOT" && pwd -P)"

INTERACTIVE=0
if [ -r /dev/tty ] && (: < /dev/tty) 2>/dev/null; then INTERACTIVE=1; fi

# choose "<question>" "<option 1>" "<option 2>" ... -> CHOICE = 1..n (1 is the default); 0 without a terminal
choose() {
  CHOICE=0
  [ "$INTERACTIVE" -eq 1 ] || return 0
  _question="$1"; shift
  say ''
  say "$_question"
  _i=1
  for _option in "$@"; do say "  $_i) $_option"; _i=$((_i + 1)); done
  _count=$#
  while :; do
    printf 'Your choice [1]: ' > /dev/tty
    IFS= read -r _answer < /dev/tty || _answer=''
    [ -n "$_answer" ] || _answer=1
    case "$_answer" in
      *[!0-9]*) ;;
      *) if [ "$_answer" -ge 1 ] && [ "$_answer" -le "$_count" ]; then CHOICE="$_answer"; return 0; fi ;;
    esac
    say "Please type a number from 1 to $_count."
  done
}

# -- PLUGIN-BRIEF.md, section "Testing online" ---------------------------------------------------------------------------
BRIEF_TEST_ONLINE=''
BRIEF_AUTO=0
if [ -f "$BRIEF" ]; then
  BRIEF_TEST_ONLINE="$(sed -n 's/^[[:space:]]*[-*][[:space:]]*[Tt]est online:[[:space:]]*\([A-Za-z]*\).*/\1/p' "$BRIEF" | head -n 1 | tr '[:upper:]' '[:lower:]')"
  if grep -qi '^[[:space:]]*[-*][[:space:]]*set up automatically:[[:space:]]*allowed' "$BRIEF"; then BRIEF_AUTO=1; fi
fi

# -- "Set up automatically: allowed", confirmed on this computer ---------------------------------------------------------
# Which repositories' "allowed" was confirmed in a terminal: per computer and account, outside every repository, one
# repository folder per line.
CONSENT_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/eremi/dev-server/setup-allowed"
consent_saved() { [ -f "$CONSENT_FILE" ] && grep -Fqx -- "$REPO_ROOT" "$CONSENT_FILE" 2>/dev/null; }
forget_consent() {
  [ -f "$CONSENT_FILE" ] || return 0
  _kept="$(grep -Fvx -- "$REPO_ROOT" "$CONSENT_FILE" || true)"
  if [ -n "$_kept" ]; then printf '%s\n' "$_kept" > "$CONSENT_FILE"; else rm -f "$CONSENT_FILE"; fi
}
save_consent() {
  mkdir -p "$(dirname -- "$CONSENT_FILE")" || finish 1 "could not create $(dirname -- "$CONSENT_FILE")."
  forget_consent
  printf '%s\n' "$REPO_ROOT" >> "$CONSENT_FILE" || finish 1 "could not write $CONSENT_FILE."
  line "Remembered for this repository on this computer ($CONSENT_FILE). Undo: sh dev-server/ensure.sh --ask-first"
}
# The brief allows setting up without asking, but nobody on this computer said so yet (the line may be another
# developer's, committed to the repository): ask once, in the terminal. Without a terminal nothing is assumed.
CONSENT_ASKED=0
confirm_brief_consent() {
  [ "$AUTO" -eq 0 ] && [ "$BRIEF_AUTO" -eq 1 ] && [ "$CONSENT_ASKED" -eq 0 ] || return 0
  CONSENT_ASKED=1
  say ''
  line 'PLUGIN-BRIEF.md says "Set up automatically: allowed". That line is part of the repository, so it may be someone'
  line "else's answer - it counts on this computer only once you confirm it."
  choose 'Let this script set up the test server for this repository without asking from now on?' \
    'Yes - for this repository on this computer (every step is still printed)' 'No - ask me each time'
  if [ "$CHOICE" -eq 1 ]; then save_consent; AUTO=1; fi
}
if [ "$MODE" = 'ask-first' ]; then
  forget_consent
  line 'This computer asks again before the test server is set up for this repository.'
  exit 0
fi
# Without asking: --yes, or the brief's "allowed" once it was confirmed on this computer (confirm_brief_consent).
AUTO=0
if [ "$YES" -eq 1 ]; then AUTO=1; elif [ "$BRIEF_AUTO" -eq 1 ] && consent_saved; then AUTO=1; fi

# -- Port ----------------------------------------------------------------------------------------------------------------
PORT_GIVEN=0
if [ -n "$PORT" ]; then PORT_GIVEN=1
elif [ -n "${EREMI_DEV_SERVER_PORT:-}" ]; then PORT="$EREMI_DEV_SERVER_PORT"; PORT_GIVEN=1
else PORT="$DEFAULT_PORT"; fi
case "$PORT" in ''|*[!0-9]*) finish 2 "the port '$PORT' is not a number." ;; esac
if [ "$PORT" -lt 1 ] || [ "$PORT" -gt 65535 ]; then finish 2 'the port must be 1-65535.'; fi

# -- Probes --------------------------------------------------------------------------------------------------------------
http_get() { # http_get <url> -> the body; never through a proxy (the test server refuses proxy headers)
  if command -v curl >/dev/null 2>&1; then curl -s --noproxy '*' -m 3 "$1" 2>/dev/null || true
  elif command -v wget >/dev/null 2>&1; then wget -q --no-proxy -T 3 -O - "$1" 2>/dev/null || true
  fi
}

health() { # 0 = answers as a test server, 12 = nothing answers, 13 = something else answers
  _body="$(http_get "http://127.0.0.1:$1/api/health")"
  [ -n "$_body" ] || return 12
  case "$_body" in *'"devServer":true'*|*'"devServer": true'*) return 0 ;; esac
  return 13
}

ESC="$(printf '\033')"
STATE_CODE=10
STATE_TEXT=''
get_state() { # the installer's --check: STATE_CODE (its exit code), STATE_TEXT (its "key: value" lines)
  if [ ! -f "$INSTALLED" ]; then STATE_CODE=10; STATE_TEXT='eremi-dev-server: missing'; return 0; fi
  if [ "$PORT_GIVEN" -eq 1 ]; then
    STATE_TEXT="$(sh "$INSTALLED" --dev --check --port "$PORT" 2>&1)"; STATE_CODE=$?
  else
    STATE_TEXT="$(sh "$INSTALLED" --dev --check 2>&1)"; STATE_CODE=$?
  fi
  STATE_TEXT="$(printf '%s\n' "$STATE_TEXT" | sed "s/${ESC}\[[0-9;]*m//g")"
}
value() { printf '%s\n' "$STATE_TEXT" | sed -n "s/^$1:[[:space:]]*//p" | head -n 1; }

state_port() {
  _p="$(value address | sed -n 's/.*:\([0-9][0-9]*\)[[:space:]]*$/\1/p')"
  if [ -n "$_p" ]; then printf '%s' "$_p"; else printf '%s' "$PORT"; fi
}
same_root() { [ "$(value plugins-root)" = "$PLUGINS_ROOT" ]; }

as_admin() { # Linux: the test server is a systemd service (sudo); macOS: a launchd agent of this account (no sudo)
  if [ "$OS" = 'linux' ] && [ "$(id -u)" -ne 0 ]; then sudo "$@"; else "$@"; fi
}

installed_action() { # installed_action start|stop -> the installer's exit code
  if [ "$PORT_GIVEN" -eq 1 ] && [ "$1" = 'start' ]; then as_admin sh "$INSTALLED" --dev "--$1" --port "$PORT"
  else as_admin sh "$INSTALLED" --dev "--$1"; fi
}

# >>> dist-sums ───────────────────────────────────────────────────────────────
# The signed checksum list of the Eremi download store. Every download is checked against SHA256SUMS, and SHA256SUMS
# against its detached Ed25519 signature SHA256SUMS.sig, made with Eremi's distribution key. No list, no signature, a
# signature that does not hold or no line for the file = no install, never a warning and on.
# The public keys are built in, never fetched (a key from the store would vouch for the store): newest first, raw 32
# bytes in base64, separated by spaces. A new key is added here, and shipped, before anything is signed with it.
# The block is byte-identical in every Eremi script that downloads from the store; a test holds the copies and their
# keys together.
EREMI_DIST_KEYS='ToEvDcEtOjr8rqGHpS5eupi3aBGHHe3wRtVQp0C3Hxk='

dist_openssl() { # dist_openssl <work dir> -> the path of an openssl that checks Ed25519 signatures (OpenSSL >= 1.1.1)
  # Asked, not read off a version string: it must accept RFC 8032 test 2 and refuse the same signature on another
  # message. macOS ships LibreSSL, which cannot do this - Homebrew's or MacPorts' OpenSSL can.
  printf 'r' > "$1/.dist-probe.msg" && printf 'x' > "$1/.dist-probe.bad" || return 1
  printf '%s\n' '-----BEGIN PUBLIC KEY-----' 'MCowBQYDK2VwAyEAPUAXw+hDiVqStwqnTRt+vJyYLM8uxJaMwM1V8Sr0Zgw=' \
    '-----END PUBLIC KEY-----' > "$1/.dist-probe.pem" || return 1
  _ds_found=''
  for _ds_ssl in openssl /opt/homebrew/opt/openssl@3/bin/openssl /usr/local/opt/openssl@3/bin/openssl /opt/local/bin/openssl; do
    command -v "$_ds_ssl" >/dev/null 2>&1 || continue
    printf '%s' 'kqAJqfDUyrhyDoILX2QlQKKye1QWUD+Ps3YiI+vbadoIWsHkPhWZbkWPNhPQ8R2MOHsurrQwKu6wDSkWErsMAA==' \
      | "$_ds_ssl" base64 -d -A > "$1/.dist-probe.sig" 2>/dev/null || continue
    if "$_ds_ssl" pkeyutl -verify -pubin -inkey "$1/.dist-probe.pem" -rawin -in "$1/.dist-probe.msg" \
         -sigfile "$1/.dist-probe.sig" >/dev/null 2>&1 \
      && ! "$_ds_ssl" pkeyutl -verify -pubin -inkey "$1/.dist-probe.pem" -rawin -in "$1/.dist-probe.bad" \
         -sigfile "$1/.dist-probe.sig" >/dev/null 2>&1; then
      _ds_found="$_ds_ssl"
      break
    fi
  done
  rm -f "$1/.dist-probe.msg" "$1/.dist-probe.bad" "$1/.dist-probe.pem" "$1/.dist-probe.sig"
  [ -n "$_ds_found" ] || return 1
  printf '%s' "$_ds_found"
}

dist_sums_verify() { # dist_sums_verify <SHA256SUMS> <SHA256SUMS.sig> -> 0 signed by a key of EREMI_DIST_KEYS, 1 not, 2 no openssl
  _ds_dir="$(dirname "$1")"
  _ds_ssl="$(dist_openssl "$_ds_dir")" || return 2
  [ -s "$1" ] && [ -s "$2" ] || return 1
  _ds_sig="$(tr -d ' \t\r\n' < "$2")"
  printf '%s' "$_ds_sig" | grep -Eqx '[A-Za-z0-9+/]{86}==' || return 1
  printf '%s' "$_ds_sig" | "$_ds_ssl" base64 -d -A > "$_ds_dir/.dist-sums.sig" 2>/dev/null \
    || { rm -f "$_ds_dir/.dist-sums.sig"; return 1; }
  _ds_rc=1
  for _ds_key in $EREMI_DIST_KEYS; do
    printf '%s' "$_ds_key" | grep -Eqx '[A-Za-z0-9+/]{43}=' || continue
    # SubjectPublicKeyInfo of an Ed25519 key = a fixed 12-byte prefix (base64 MCowBQYDK2VwAyEA) + the 32 raw bytes.
    printf '%s\n' '-----BEGIN PUBLIC KEY-----' "MCowBQYDK2VwAyEA$_ds_key" '-----END PUBLIC KEY-----' > "$_ds_dir/.dist-sums.pem"
    if "$_ds_ssl" pkeyutl -verify -pubin -inkey "$_ds_dir/.dist-sums.pem" -rawin -in "$1" \
         -sigfile "$_ds_dir/.dist-sums.sig" >/dev/null 2>&1; then
      _ds_rc=0
      break
    fi
  done
  rm -f "$_ds_dir/.dist-sums.sig" "$_ds_dir/.dist-sums.pem"
  return "$_ds_rc"
}

dist_sums_entry() { # dist_sums_entry <SHA256SUMS> <file name> -> the file's SHA-256 (64 lower-case hex), or 1
  # Matched on the field: sha256sum writes "<hash>  <name>" in text mode and "<hash> *<name>" in binary mode.
  _ds_hash="$(awk -v f="$2" '$2 == f || $2 == "*" f { print tolower($1); exit }' "$1" 2>/dev/null)"
  printf '%s' "$_ds_hash" | grep -Eqx '[0-9a-f]{64}' || return 1
  printf '%s' "$_ds_hash"
}

dist_sha256() { # dist_sha256 <file> -> its SHA-256 in lower-case hex, or 1
  if command -v sha256sum >/dev/null 2>&1; then _ds_hash="$(sha256sum "$1" | cut -d' ' -f1)"
  elif command -v shasum >/dev/null 2>&1; then _ds_hash="$(shasum -a 256 "$1" | cut -d' ' -f1)"
  elif command -v openssl >/dev/null 2>&1; then _ds_hash="$(openssl dgst -sha256 -r "$1" | cut -d' ' -f1)"
  else return 1; fi
  printf '%s' "$_ds_hash" | grep -Eqx '[0-9a-f]{64}' || return 1
  printf '%s' "$_ds_hash"
}

# shellcheck disable=SC2034 # DIST_PROBLEM and DIST_SHA256 are read by the caller
dist_check() { # dist_check <SHA256SUMS> <SHA256SUMS.sig> <file> -> 0 when <file> is the one the signed list names
  # Otherwise 1 (2: no openssl that can check it) and DIST_PROBLEM says why in one sentence. On 0, DIST_SHA256 = its hash.
  DIST_PROBLEM=''
  DIST_SHA256=''
  [ -s "$1" ] || { DIST_PROBLEM='the checksum list SHA256SUMS is missing'; return 1; }
  [ -s "$2" ] || { DIST_PROBLEM='the signature SHA256SUMS.sig is missing - an unsigned checksum list is not trusted'; return 1; }
  _ds_v=0
  dist_sums_verify "$1" "$2" || _ds_v=$?
  if [ "$_ds_v" -eq 2 ]; then
    DIST_PROBLEM='no OpenSSL 1.1.1 or newer to check the signature of SHA256SUMS (Debian/Ubuntu: apt-get install openssl, Alpine: apk add openssl, macOS: brew install openssl@3)'
    return 2
  fi
  [ "$_ds_v" -eq 0 ] || { DIST_PROBLEM='the signature of SHA256SUMS does not hold - this is not a checksum list Eremi published'; return 1; }
  _ds_name="$(basename "$3")"
  _ds_want="$(dist_sums_entry "$1" "$_ds_name")" || { DIST_PROBLEM="SHA256SUMS has no line for $_ds_name"; return 1; }
  _ds_have="$(dist_sha256 "$3")" || { DIST_PROBLEM="cannot compute the SHA-256 of $_ds_name (sha256sum is missing)"; return 1; }
  [ "$_ds_have" = "$_ds_want" ] || { DIST_PROBLEM="checksum mismatch - $_ds_name is not the published file"; return 1; }
  DIST_SHA256="$_ds_want"
  return 0
}
# <<< dist-sums ───────────────────────────────────────────────────────────────

# -- Download ------------------------------------------------------------------------------------------------------------
fetch() { # fetch <url> <file>
  if command -v curl >/dev/null 2>&1; then curl -fsSL --retry 2 -o "$2" "$1"
  elif command -v wget >/dev/null 2>&1; then wget -q -O "$2" "$1"
  else finish 1 'neither curl nor wget is installed.'
  fi
}

INSTALLER=''
get_server_archive() { # the Eremi server for this computer from the download store, checked, unpacked -> INSTALLER
  [ -n "$RID" ] || finish 1 "the Eremi server has no build for this processor ($(uname -m))."
  WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/eremi-test-server.XXXXXX")" || finish 1 'could not create a temporary folder.'
  _version="$VERSION"
  if [ -z "$_version" ]; then
    step "Looking up the newest $CHANNEL Eremi server"
    fetch "$DOWNLOAD_BASE/server/$CHANNEL/latest.json" "$WORK_DIR/latest.json" \
      || finish 1 "the Eremi download store does not answer ($DOWNLOAD_BASE). Check the internet connection, or pass --version."
    _version="$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$WORK_DIR/latest.json" | head -n 1)"
  fi
  case "$_version" in ''|*[!0-9A-Za-z.-]*) finish 1 "no usable server version ('$_version')." ;; esac
  _archive="eremi-api-$_version-$RID.tar.gz"
  step "Downloading the Eremi server $_version ($RID)"
  fetch "$DOWNLOAD_BASE/server/$CHANNEL/$_version/$_archive" "$WORK_DIR/$_archive" \
    || finish 1 "download failed: $DOWNLOAD_BASE/server/$CHANNEL/$_version/$_archive"
  fetch "$DOWNLOAD_BASE/server/$CHANNEL/$_version/SHA256SUMS" "$WORK_DIR/SHA256SUMS" \
    || finish 1 'the checksum list (SHA256SUMS) is not available - not installing an unchecked download.'
  # The list counts only with Eremi's signature (dist-sums block above): no signature, a wrong one, no line for the archive
  # or a mismatch = nothing is installed.
  fetch "$DOWNLOAD_BASE/server/$CHANNEL/$_version/SHA256SUMS.sig" "$WORK_DIR/SHA256SUMS.sig" 2>/dev/null \
    || rm -f "$WORK_DIR/SHA256SUMS.sig"
  dist_check "$WORK_DIR/SHA256SUMS" "$WORK_DIR/SHA256SUMS.sig" "$WORK_DIR/$_archive" \
    || finish 1 "$DIST_PROBLEM - nothing was installed."
  line 'signature and checksum ok'
  mkdir -p "$WORK_DIR/server"
  tar -xzf "$WORK_DIR/$_archive" -C "$WORK_DIR/server" || finish 1 'could not unpack the server archive.'
  INSTALLER="$WORK_DIR/server/install.sh"
  [ -f "$INSTALLER" ] || finish 1 'the server archive holds no installer (install.sh).'
  grep -q -e '--eremi-dev-server' "$INSTALLER"     || finish 1 "the Eremi server $_version is too old for the test server. Try --channel beta, or wait for the next Eremi server release."
}

# -- What the person reads before anything is installed ----------------------------------------------------------------
plan() {
  say ''
  say 'What setting up the test server does:'
  if [ "$OS" = 'macos' ]; then
    line '1. downloads the Eremi server for macOS from the Eremi download store and checks its signed checksum'
    line "2. installs it in ~/Library/Application Support/EremiDevServer as a launchd agent of your account (no sudo)"
    line '3. installs PostgreSQL 17 with Homebrew if it is missing, and creates the test server'"'"'s own database'
  else
    line '1. downloads the Eremi server for Linux from the Eremi download store and checks its signed checksum'
    line "2. installs it in /opt/eremi-dev as the systemd service eremi-dev, running as your account ($(id -un)) - sudo asks for your password"
    line '3. installs PostgreSQL with apt if it is missing, and creates the test server'"'"'s own database'
  fi
  line "4. it listens on http://127.0.0.1:$PORT only and loads this plugin's server half from"
  line "   $PLUGINS_ROOT"
  line '5. no licence key: root and 3 test persons. Its own database - never put real data on it.'
  if [ "$OS" = 'macos' ]; then line "Remove it later: sh \"$INSTALLED\" --dev --uninstall"
  else line "Remove it later: sudo sh $INSTALLED --dev --uninstall"; fi
}

install_server() { # downloads and runs the installer -> its exit code
  if [ "$OS" = 'linux' ] && [ "$(id -u)" -eq 0 ] && [ -z "${SUDO_USER:-}" ]; then
    finish 1 'run this as your own account, not as root - the test server runs as you (sudo is asked for when needed).'
  fi
  if [ "$OS" = 'macos' ] && [ "$(id -u)" -eq 0 ]; then finish 1 'on macOS run this without sudo - the test server is a service of your own account.'; fi
  get_server_archive
  if [ "$OS" = 'linux' ]; then step 'Installing the test server (sudo asks for your password)'; else step 'Installing the test server'; fi
  # The person agreed above (or confirmed "allowed" on this computer, or passed --yes): --yes lets the installer install
  # PostgreSQL without asking again.
  _rc=0
  if [ "$PORT_GIVEN" -eq 1 ]; then as_admin sh "$INSTALLER" --dev --plugins-root "$PLUGINS_ROOT" --yes --port "$PORT" || _rc=$?
  else as_admin sh "$INSTALLER" --dev --plugins-root "$PLUGINS_ROOT" --yes || _rc=$?; fi
  return "$_rc"
}

# -- Ready ---------------------------------------------------------------------------------------------------------------
ready() {
  _address="$(value address)"
  [ -n "$_address" ] || _address="http://127.0.0.1:$PORT"
  say ''
  say "Test server ready: $_address"
  line 'Only this computer reaches it. No licence key: root and 3 test persons. Its own database - no real data.'
  line "It runs the server half of this plugin from $PLUGINS_ROOT (your build)."
  if [ "$(value setup)" = 'unclaimed' ]; then
    say ''
    say 'Connect Eremi to it once:'
    line "1. In Eremi: New workspace > Online > address $_address"
    _code="$(value setup-code)"
    if [ -n "$_code" ]; then line "2. Setup code: $_code"
    else line "2. Setup code: sh \"$INSTALLED\" --dev --check (line setup-code)"; fi
    line '3. Follow the guide: it creates your administrator and a workspace on the test server.'
  else
    line "Open your online workspace on $_address (New workspace > Online, if this Eremi does not list it yet)."
  fi
  line 'Eremi shows "Development server" in the title bar while you work on it.'
  line 'After every build of the server half the test server has to restart to run it - the F5 entry'
  line '"Eremi + test server" does that (or run this script with --before-build before and without it after the build).'
}

# -- Main ----------------------------------------------------------------------------------------------------------------
if [ "$MODE" = 'before-build' ]; then
  [ -f "$INSTALLED" ] || exit 0
  get_state
  case "$(value service)" in running*) ;; *) exit 0 ;; esac
  same_root || exit 0
  step 'Stopping the test server for the build (it starts again with the new server half afterwards)'
  installed_action stop || warn 'could not stop it - it keeps running the previous server half until it restarts.'
  exit 0
fi

if [ "$MODE" = 'start-eremi' ]; then
  GUI="$(find "$PLUGINS_ROOT" -maxdepth 2 -name '*.Plugin.GUI.csproj' | head -n 1)"
  [ -n "$GUI" ] || finish 2 "no *.Plugin.GUI project under $PLUGINS_ROOT."
  set --
  [ "$PORT_GIVEN" -eq 0 ] || set -- "$@" --port "$PORT"
  [ "$YES" -eq 0 ] || set -- "$@" --yes
  set -- "$@" --channel "$CHANNEL"
  [ -z "$VERSION" ] || set -- "$@" --version "$VERSION"
  sh "$0" --before-build "$@"
  step "Building $(basename "$GUI" .csproj)"
  dotnet build "$GUI" '-t:Build;EremiPrepareDevStart' || finish 1 'the build failed - see above.'
  sh "$0" "$@" || exit $?
  step 'Starting Eremi with this plugin'
  exec dotnet run --no-build --project "$GUI"
fi

if [ "$BRIEF_TEST_ONLINE" = 'no' ] && [ "$MODE" = 'ensure' ]; then
  warn 'PLUGIN-BRIEF.md says this plugin is not tested online - going on, because the test server was asked for.'
fi

get_state

if [ "$MODE" = 'check-only' ]; then
  printf '%s\n' "$STATE_TEXT"
  if [ "$STATE_CODE" -eq 0 ] && ! same_root; then
    say "this-plugin: not loaded (the test server loads '$(value plugins-root)')"
    exit 15
  fi
  exit "$STATE_CODE"
fi

# Not installed: say what would happen and ask.
if [ "$STATE_CODE" -eq 10 ]; then
  if health "$PORT"; then
    finish 1 "a test server already answers on http://127.0.0.1:$PORT, but its installation is not in $(dirname -- "$INSTALLED")."
  fi
  say ''
  say 'The Eremi test server is not installed on this computer yet.'
  line "It is a small Eremi server only for testing: online workspaces on it run this plugin's server half from your"
  line 'build. It runs only on this computer and never touches a real Eremi server.'
  plan
  confirm_brief_consent
  if [ "$AUTO" -eq 1 ]; then
    say ''
    line 'Setting it up now: allowed without asking (confirmed on this computer, or --yes).'
  else
    choose 'Install the test server now?' 'Yes, install it' 'Not now - go on without the test server' 'Cancel'
    case "$CHOICE" in
      1) ;;
      2) warn "not installed - online workspaces cannot run this plugin's server half."; exit 0 ;;
      0) finish 1 'run dev-server/ensure.sh in a terminal to set it up (there you can also confirm "Set up automatically: allowed" once).' ;;
      *) finish 1 'cancelled - nothing was changed.' ;;
    esac
  fi
  _rc=0; install_server || _rc=$?
  [ "$_rc" -eq 0 ] || finish 1 "the installer stopped (exit code $_rc) - its message above says why."
  get_state
fi

# Installed, but it loads another plugin folder: one server, one folder - switch it?
case "$STATE_CODE" in
  0|11|12)
    if ! same_root; then
      _other="$(value plugins-root)"
      say ''
      say 'The test server runs the plugins of another folder:'
      line "${_other:-(no folder)}"
      line 'It runs one folder at a time. Switching installs the program again; its data and databases stay.'
      confirm_brief_consent
      _switch=0
      if [ "$AUTO" -eq 1 ]; then
        _switch=1
        line 'Switching it to this repository: allowed without asking (confirmed on this computer, or --yes).'
      else
        choose "Let it run the plugins of this repository ($PLUGINS_ROOT)?" 'Yes, switch it to this repository' 'No - keep the other folder and go on' 'Cancel'
        case "$CHOICE" in
          1) _switch=1 ;;
          2) warn "kept - online workspaces on it do not run this plugin's server half." ;;
          0) finish 1 'run dev-server/ensure.sh in a terminal to switch it.' ;;
          *) finish 1 'cancelled - nothing was changed.' ;;
        esac
      fi
      if [ "$_switch" -eq 1 ]; then
        _rc=0; install_server || _rc=$?
        [ "$_rc" -eq 0 ] || finish 1 "the installer stopped (exit code $_rc) - its message above says why."
        get_state
      fi
    fi ;;
esac

# Installed but not running: start it (starting installs nothing, so it does not ask).
case "$STATE_CODE" in
  11|12)
    if [ "$OS" = 'linux' ]; then step 'Starting the test server (sudo may ask for your password)'; else step 'Starting the test server'; fi
    installed_action start || true
    get_state ;;
esac

_port="$(state_port)"
case "$STATE_CODE" in
  0) ready; finish 0 ;;
  13) finish 1 "another program answers on port $_port. Stop it, or give the test server another port (EREMI_DEV_SERVER_PORT, then run this again)." ;;
  10) finish 1 'the test server is still not installed - see the messages above.' ;;
  11) finish 1 'PostgreSQL is not running, so the test server cannot start. Start PostgreSQL, then run this again.' ;;
  12)
    if [ "$OS" = 'macos' ]; then finish 1 "the test server does not answer on port $_port. Its log: ~/Library/Logs/Eremi Dev Server/"
    else finish 1 "the test server does not answer on port $_port. Its log: journalctl -u eremi-dev"; fi ;;
  *) finish 1 "unexpected state (code $STATE_CODE) - see the messages above." ;;
esac
