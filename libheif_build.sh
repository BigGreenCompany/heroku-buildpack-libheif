#!/bin/bash
set -ex

BUILD_DIR=$1  # Passed from bin/compile

# Setup build environment for Heroku
export LD_LIBRARY_PATH="$BUILD_DIR/.apt/lib:$LD_LIBRARY_PATH"
export PKG_CONFIG_PATH="$BUILD_DIR/.apt/lib/pkgconfig:$PKG_CONFIG_PATH"
export CFLAGS="-I$BUILD_DIR/.apt/include"
export LDFLAGS="-L$BUILD_DIR/.apt/lib"

# Set installation and build directories
INSTALL_DIR="$BUILD_DIR/.heroku/vendor/libheif"
BUILD_TMP="/tmp/libheif-build"

# Clean and recreate build directory
rm -rf "$BUILD_TMP"
mkdir -p "$BUILD_TMP"
cd "$BUILD_TMP"

LIBHEIF_VERSION=1.23.7
LIBHEIF_SHA256=f7483e818503ea6224c8863e4a56ac02c7089021a98472c811c12aa19faf2475
LIBDE265_VERSION=1.1.3
LIBDE265_SHA256=554228bd17788c99a7e63b37ab5634722190e6e2bf60c1dcb01cef328e133905
LIBDE265_TARBALL="libde265-${LIBDE265_VERSION}.tar.gz"
LIBDE265_URL="https://github.com/BigGreenCompany/heroku-buildpack-libheif/releases/download/v${LIBHEIF_VERSION}/${LIBDE265_TARBALL}"

echo "⬇️ Downloading libde265 ${LIBDE265_VERSION} from release"
curl -fL "$LIBDE265_URL" -o "$LIBDE265_TARBALL"
echo "$LIBDE265_SHA256  $LIBDE265_TARBALL" | sha256sum -c
tar xzf "$LIBDE265_TARBALL"
cmake -S "libde265-${LIBDE265_VERSION}" -B libde265-build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$INSTALL_DIR"
make -C libde265-build -j4 install
export LD_LIBRARY_PATH="$INSTALL_DIR/lib:$LD_LIBRARY_PATH"

# Download and extract libheif (from self-hosted release)
LIBHEIF_TARBALL="libheif-${LIBHEIF_VERSION}.tar.gz"
LIBHEIF_URL="https://github.com/BigGreenCompany/heroku-buildpack-libheif/releases/download/v${LIBHEIF_VERSION}/${LIBHEIF_TARBALL}"

echo "⬇️ Downloading libheif ${LIBHEIF_VERSION} from release"
curl -fL "$LIBHEIF_URL" -o "$LIBHEIF_TARBALL"

echo "$LIBHEIF_SHA256  $LIBHEIF_TARBALL" | sha256sum -c

# Extract and enter source dir
tar xzf "$LIBHEIF_TARBALL"
cd "libheif-${LIBHEIF_VERSION}"

# Create install structure so Heroku doesn't drop it
mkdir -p "$INSTALL_DIR/bin" "$INSTALL_DIR/lib"

# Create and enter build directory
mkdir build && cd build

# Configure build
cmake -DCMAKE_PREFIX_PATH="$INSTALL_DIR" -DCMAKE_INSTALL_PREFIX="$INSTALL_DIR" -DBUILD_SHARED_LIBS=ON -DBUILD_HEIF_EXAMPLES=OFF ..

# Compile and install
make -j4
make install

# Debug output: show what was installed
echo "✅ Contents of $INSTALL_DIR/bin:"
ls -l "$INSTALL_DIR/bin" || echo "⚠️ bin folder not found"

echo "✅ Contents of $INSTALL_DIR/lib:"
ls -l "$INSTALL_DIR/lib" || echo "⚠️ lib folder not found"
