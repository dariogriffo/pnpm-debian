#!/bin/bash
pnpm_VERSION=$1
BUILD_VERSION=$2
ARCH=${3:-amd64}  # Default to amd64 if no architecture specified

if [ -z "$pnpm_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <pnpm_version> <build_version> [architecture]"
    echo "Example: $0 12.30.1 1 arm64"
    echo "Example: $0 12.30.1 1 all    # Build for all architectures"
    echo "Supported architectures: amd64, arm64, riscv64, ppc64el, s390x, loong64, all"
    exit 1
fi

# Debian architecture -> upstream release asset (pnpm-linux-<arch>.tar.gz).
# These are the glibc builds; upstream's -musl variants are not used.
get_pnpm_release() {
    case "$1" in
        "amd64")   echo "pnpm-linux-x64" ;;
        "arm64")   echo "pnpm-linux-arm64" ;;
        "riscv64") echo "pnpm-linux-riscv64" ;;
        "ppc64el") echo "pnpm-linux-ppc64" ;;
        "s390x")   echo "pnpm-linux-s390x" ;;
        "loong64") echo "pnpm-linux-loong64" ;;
        *)         echo "" ;;
    esac
}

# glibc floor of upstream's binaries per architecture (highest GLIBC_ symbol
# version they need, measured with readelf --dyn-syms on 12.30.1). They link
# only glibc and libgcc_s.
get_libc_min() {
    case "$1" in
        "riscv64") echo "2.27" ;;
        "loong64") echo "2.36" ;;
        *)         echo "2.18" ;;
    esac
}

# Shell completions are plain scripts that call `pnpm completion-server`, the
# same for every architecture. Generate them once with a binary this machine
# can run.
make_completions() {
    [ -f pnpm-completions/pnpm.bash ] && return 0

    local host_release
    case "$(uname -m)" in
        x86_64)  host_release="pnpm-linux-x64" ;;
        aarch64) host_release="pnpm-linux-arm64" ;;
        *) echo "❌ Cannot generate completions on $(uname -m)"; return 1 ;;
    esac

    rm -rf pnpm-completions && mkdir -p pnpm-completions/host
    if ! wget -q "https://github.com/pnpm/pnpm/releases/download/v${pnpm_VERSION}/${host_release}.tar.gz" -O pnpm-completions/host.tar.gz; then
        echo "❌ Failed to download $host_release for the completions"
        return 1
    fi
    tar -xzf pnpm-completions/host.tar.gz -C pnpm-completions/host pnpm || return 1
    pnpm-completions/host/pnpm completion bash > pnpm-completions/pnpm.bash || return 1
    pnpm-completions/host/pnpm completion fish > pnpm-completions/pnpm.fish || return 1
    # Upstream's zsh script is meant to be eval'd from .zshrc: it defines
    # _pnpm_completion and registers it with compdef. Loaded from fpath as
    # _pnpm it must also complete the first time it is called.
    { pnpm-completions/host/pnpm completion zsh; echo '_pnpm_completion "$@"'; } > pnpm-completions/_pnpm || return 1
    rm -rf pnpm-completions/host pnpm-completions/host.tar.gz
    for f in pnpm.bash pnpm.fish _pnpm; do
        grep -q 'completion-server' "pnpm-completions/$f" || { echo "❌ Unexpected completion script: $f"; return 1; }
    done
}

# Function to build for a specific architecture
build_architecture() {
    local build_arch=$1
    local pnpm_release

    pnpm_release=$(get_pnpm_release "$build_arch")
    if [ -z "$pnpm_release" ]; then
        echo "❌ Unsupported architecture: $build_arch"
        echo "Supported architectures: amd64, arm64, riscv64, ppc64el, s390x, loong64"
        return 1
    fi

    echo "Building for architecture: $build_arch using $pnpm_release"

    make_completions || return 1

    # Clean up any previous builds for this architecture
    rm -rf "$pnpm_release" || true
    rm -f "${pnpm_release}.tar.gz" || true

    if ! wget -q "https://github.com/pnpm/pnpm/releases/download/v${pnpm_VERSION}/${pnpm_release}.tar.gz"; then
        echo "❌ Failed to download pnpm for $build_arch"
        return 1
    fi

    # The tarball is flat: the pnpm executable plus dist/, the node-gyp
    # payload pnpm looks for beside the executable.
    mkdir -p "$pnpm_release"
    if ! tar -xzf "${pnpm_release}.tar.gz" -C "$pnpm_release"; then
        echo "❌ Failed to extract pnpm for $build_arch"
        return 1
    fi
    rm -f "${pnpm_release}.tar.gz"

    if [ ! -f "$pnpm_release/pnpm" ] || [ ! -f "$pnpm_release/dist/node-gyp-bin/node-gyp" ]; then
        echo "❌ Unexpected tarball layout: $pnpm_release/pnpm or dist/node-gyp-bin/node-gyp not found"
        return 1
    fi

    # One package for every suite: upstream ships one binary per architecture.
    # The fixed ~griffo keeps it below a distro's own build of the same version.
    FULL_VERSION="$pnpm_VERSION-${BUILD_VERSION}~griffo_${build_arch}"
    echo "  Building $FULL_VERSION"

    if ! docker build . -t "pnpm-$build_arch" \
        --build-arg pnpm_VERSION="$pnpm_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg LIBC_MIN="$(get_libc_min "$build_arch")" \
        --build-arg PNPM_RELEASE="$pnpm_release"; then
        echo "❌ Failed to build Docker image for $build_arch"
        return 1
    fi

    id="$(docker create "pnpm-$build_arch")"
    if ! docker cp "$id:/pnpm_$FULL_VERSION.deb" - > "./pnpm_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb package for $build_arch"
        return 1
    fi
    docker rm "$id" > /dev/null || true

    if ! tar -xf "./pnpm_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb contents for $build_arch"
        return 1
    fi

    rm -rf "$pnpm_release" || true

    echo "✅ Successfully built for $build_arch"
    return 0
}

# Main build logic
if [ "$ARCH" = "all" ]; then
    echo "🚀 Building pnpm $pnpm_VERSION-$BUILD_VERSION for all supported architectures..."
    echo ""

    # Every Linux glibc architecture upstream publishes that Debian/Ubuntu have
    ARCHITECTURES=("amd64" "arm64" "riscv64" "ppc64el" "s390x" "loong64")

    for build_arch in "${ARCHITECTURES[@]}"; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="

        if ! build_architecture "$build_arch"; then
            echo "❌ Failed to build for $build_arch"
            exit 1
        fi

        echo ""
    done

    echo "🎉 All architectures built successfully!"
    echo "Generated packages:"
    ls -la pnpm_*.deb
else
    if ! build_architecture "$ARCH"; then
        exit 1
    fi
fi
rm -rf pnpm-completions
