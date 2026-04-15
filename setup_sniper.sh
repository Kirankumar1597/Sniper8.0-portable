#!/bin/bash

# =============================================================================
# Sniper 8.0 Setup Script
# =============================================================================
# This script supports two environments:
#   1. Local machine with sudo access (installs packages via apt)
#   2. University/shared server with environment modules (no sudo needed)
#
# Usage:
#   Local machine:    ./setup_sniper.sh
#   Shared server:    ./setup_sniper.sh --module
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ---------------------------------------------------------------------------
# Option A: Local machine setup (requires sudo)
# ---------------------------------------------------------------------------
setup_local() {
    echo "=== Installing packages (requires sudo) ==="
    sudo apt-get update
    sudo apt-get install -y build-essential zlib1g-dev libbz2-dev libboost-dev \
        libsqlite3-dev gfortran m4 python2 git mpich gnuplot gcc g++

    # Install Intel Pin if not already extracted
    if [ ! -d "$SCRIPT_DIR/pin_kit" ]; then
        echo "=== Extracting Intel Pin ==="
        tar -xvf "$SCRIPT_DIR/pin-3.22-98547-g7a303a835-gcc-linux.tar.gz" -C "$SCRIPT_DIR"
        ln -sf "$SCRIPT_DIR/pin-3.22-98547-g7a303a835-gcc-linux" "$SCRIPT_DIR/pin_kit"
    fi

    # Set environment variables
    export SNIPER_ROOT="$SCRIPT_DIR"
    export GRAPHITE_ROOT="$SNIPER_ROOT"
    export BENCHMARKS_ROOT="$SNIPER_ROOT/benchmarks"

    # Persist to ~/.bashrc
    for var in SNIPER_ROOT GRAPHITE_ROOT BENCHMARKS_ROOT; do
        val="${!var}"
        grep -q "export $var=" ~/.bashrc 2>/dev/null && \
            sed -i "s|export $var=.*|export $var=$val|" ~/.bashrc || \
            echo "export $var=$val" >> ~/.bashrc
    done

    echo "=== Building Sniper ==="
    cd "$SNIPER_ROOT"
    make

    echo "=== Building benchmarks ==="
    cd "$BENCHMARKS_ROOT"
    make

    echo ""
    echo "=== Setup complete! ==="
    echo "Run: source ~/.bashrc"
    echo "Test: cd \$BENCHMARKS_ROOT && ./run-sniper -p splash2-radix -i small -n 4 -c small"
}

# ---------------------------------------------------------------------------
# Option B: Shared server setup (uses environment modules, no sudo)
# ---------------------------------------------------------------------------
setup_module() {
    echo "=== Shared server setup (no sudo required) ==="
    echo ""
    echo "This mode assumes:"
    echo "  - The 'sniper-8.0' and a GCC module are available via 'module load'"
    echo "  - You only need to compile the SPLASH-2 benchmarks"
    echo ""

    # Check for module command
    if ! command -v module &>/dev/null; then
        echo "ERROR: 'module' command not found. Are environment modules installed?"
        echo "Try: source /etc/profile.d/modules.sh"
        exit 1
    fi

    echo "Loading modules..."
    module load sniper-8.0 2>/dev/null || echo "WARNING: sniper-8.0 module not found"
    module load gcc-8.3.0  2>/dev/null || module load gcc 2>/dev/null || echo "WARNING: gcc module not found"

    # Verify gcc is available
    if ! command -v gcc &>/dev/null; then
        echo "ERROR: gcc not found. Please load a GCC module manually:"
        echo "  module avail gcc"
        echo "  module load gcc-<version>"
        exit 1
    fi
    echo "Using: $(gcc --version | head -1)"

    # Set environment variables
    export GRAPHITE_ROOT="$SCRIPT_DIR"
    export BENCHMARKS_ROOT="$SCRIPT_DIR/benchmarks"

    echo "GRAPHITE_ROOT=$GRAPHITE_ROOT"
    echo "BENCHMARKS_ROOT=$BENCHMARKS_ROOT"

    # Build SPLASH-2 benchmarks
    echo ""
    echo "=== Building SPLASH-2 benchmarks ==="
    cd "$BENCHMARKS_ROOT/splash2/splash2/codes"
    make

    echo ""
    echo "=== Setup complete! ==="
    echo ""
    echo "Before each session, run these commands (or add to your shell rc file):"
    SHELL_NAME=$(basename "$SHELL")
    if [ "$SHELL_NAME" = "tcsh" ] || [ "$SHELL_NAME" = "csh" ]; then
        echo "  module load sniper-8.0"
        echo "  module load gcc-8.3.0"
        echo "  setenv GRAPHITE_ROOT $SCRIPT_DIR"
        echo "  setenv BENCHMARKS_ROOT $SCRIPT_DIR/benchmarks"
    else
        echo "  module load sniper-8.0"
        echo "  module load gcc-8.3.0"
        echo "  export GRAPHITE_ROOT=$SCRIPT_DIR"
        echo "  export BENCHMARKS_ROOT=$SCRIPT_DIR/benchmarks"
    fi
    echo ""
    echo "Test: cd \$BENCHMARKS_ROOT && ./run-sniper -p splash2-radix -i small -n 4 -c small"
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
if [ "$1" = "--module" ] || [ "$1" = "-m" ]; then
    setup_module
else
    setup_local
fi
