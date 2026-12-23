#!/usr/bin/env bash
# Install Lua 5.4 in a project-local environment on Linux or macOS.
# Run: bash install_lua.sh
# Activate afterward: source .lua-env/bin/activate
# No sudo, Conda, or system-wide Lua installation is required.

# Stop on errors, undefined variables, or failed pipeline commands.
set -euo pipefail

# Pin the exact release so everyone gets the same Lua version.
LUA_VERSION="5.4.9"
LUA_SHA256="2335b6c582a52654f94612bf10d2f4672805d05329aa6568b1d8cd9e5c6fb8e6"

# Install next to this script, regardless of the current working directory.
# BASH_SOURCE[0] is the path of this Bash script.
# dirname gets its parent directory; pwd returns its absolute path.
PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ENV_DIR="$PROJECT_DIR/.lua-env"

# Lua is written in C, so building it requires a compiler and make.
# Check for prerequisites without automatically modifying the system.
for tool in curl tar make cc mktemp; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "Missing required tool: $tool" >&2
        echo "Ubuntu/Debian: sudo apt install build-essential curl" >&2
        echo "macOS: xcode-select --install (and ensure curl is available)" >&2
        exit 1
    fi
done

# Pick the appropriate build target for the operating system.
case "$(uname -s)" in
    Linux)  PLATFORM=linux ;;
    Darwin) PLATFORM=macosx ;;
    *) echo "This installer supports Linux and macOS." >&2; exit 1 ;;
esac

# Create a temporary directory for the downloaded source and build files.
# trap runs the cleanup command when the installer exits, even on failure.
BUILD_DIR="$(mktemp -d)"
trap 'rm -rf -- "$BUILD_DIR"' EXIT
ARCHIVE="$BUILD_DIR/lua-$LUA_VERSION.tar.gz"

# Download the official source archive. -f fails on HTTP errors,
# -L follows redirects, and -o specifies the output filename.
echo "Downloading Lua $LUA_VERSION..."
curl -fL --retry 3 "https://www.lua.org/ftp/lua-$LUA_VERSION.tar.gz" -o "$ARCHIVE"

# Verify the download against the SHA-256 checksum published by Lua.
# Linux commonly provides sha256sum; macOS provides shasum.
if command -v sha256sum >/dev/null 2>&1; then
    printf '%s  %s\n' "$LUA_SHA256" "$ARCHIVE" | sha256sum -c -
elif command -v shasum >/dev/null 2>&1; then
    printf '%s  %s\n' "$LUA_SHA256" "$ARCHIVE" | shasum -a 256 -c -
else
    echo "No SHA-256 verification tool found." >&2
    exit 1
fi

# Extract the gzip-compressed tar archive into the temporary directory.
# -x extracts, -z decompresses gzip, -f identifies the archive,
# and -C specifies the destination directory.
tar -xzf "$ARCHIVE" -C "$BUILD_DIR"
SOURCE_DIR="$BUILD_DIR/lua-$LUA_VERSION"

# Compile Lua and run its built-in build check.
# make -C runs make inside the given directory.
make -C "$SOURCE_DIR" "$PLATFORM"
make -C "$SOURCE_DIR" test

# Install into a temporary staging directory first, then copy the files
# into the project. INSTALL_TOP overrides Lua's system-wide install path.
# This also avoids problems with spaces in the project directory path.
make -C "$SOURCE_DIR" install INSTALL_TOP="$BUILD_DIR/install"
mkdir -p "$ENV_DIR"
cp -R "$BUILD_DIR/install/." "$ENV_DIR/"

# Create directories for project-local Lua modules.
mkdir -p "$ENV_DIR/share/lua/5.4" "$ENV_DIR/lib/lua/5.4"

# Generate an activation script using a quoted heredoc.
# The quoted EOF prevents variables from expanding during installation;
# they will expand later, when the activation script is sourced.
cat <<'EOF' > "$ENV_DIR/bin/activate"
# Source this file in Bash: source .lua-env/bin/activate
# Sourcing changes the current shell; running it as a separate process
# would not change the PATH of the shell you are using.
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    echo "Use: source .lua-env/bin/activate" >&2
    exit 1
fi

# Avoid stacking multiple activations in the same shell.
if declare -F deactivate_lua >/dev/null; then
    deactivate_lua
fi

# Remember the old settings so deactivation can restore them.
_LUA_OLD_PATH="$PATH"
_LUA_OLD_PATH_54="${LUA_PATH_5_4-}"
_LUA_OLD_CPATH_54="${LUA_CPATH_5_4-}"
_LUA_HAD_PATH_54="${LUA_PATH_5_4+x}"
_LUA_HAD_CPATH_54="${LUA_CPATH_5_4+x}"

# Locate the environment based on this activation file's location.
export LUA_ENV_ACTIVE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

# PATH is the ordered list of directories searched for commands.
# Putting our bin directory first makes 'lua' use this installation.
export PATH="$LUA_ENV_ACTIVE/bin:$PATH"

# Lua searches these paths for Lua modules (.lua) and native modules (.so).
# Explicit paths keep the standard module lookup project-local, while
# still allowing modules in the current working directory.
export LUA_PATH_5_4="$LUA_ENV_ACTIVE/share/lua/5.4/?.lua;$LUA_ENV_ACTIVE/share/lua/5.4/?/init.lua;./?.lua;./?/init.lua"
export LUA_CPATH_5_4="$LUA_ENV_ACTIVE/lib/lua/5.4/?.so;./?.so"

# Restore the shell's original settings when finished.
deactivate_lua() {
    export PATH="$_LUA_OLD_PATH"
    if [[ "$_LUA_HAD_PATH_54" == x ]]; then
        export LUA_PATH_5_4="$_LUA_OLD_PATH_54"
    else
        unset LUA_PATH_5_4
    fi
    if [[ "$_LUA_HAD_CPATH_54" == x ]]; then
        export LUA_CPATH_5_4="$_LUA_OLD_CPATH_54"
    else
        unset LUA_CPATH_5_4
    fi
    unset LUA_ENV_ACTIVE _LUA_OLD_PATH _LUA_OLD_PATH_54 _LUA_OLD_CPATH_54
    unset _LUA_HAD_PATH_54 _LUA_HAD_CPATH_54
    unset -f deactivate_lua
    hash -r
}

# Clear Bash's cached command locations and report the active version.
hash -r
lua -v
EOF

# Verify the installed interpreter using its absolute path.
"$ENV_DIR/bin/lua" -v
"$ENV_DIR/bin/lua" -e 'assert(_VERSION == "Lua 5.4"); print("Lua installation verified.")'

# A script cannot change the environment of its parent shell, so the
# user must source the activation script after installation finishes.
printf '\nInstallation complete.\nActivate with:\n  source %q\n' "$ENV_DIR/bin/activate"
printf 'Deactivate with:\n  deactivate_lua\n'
