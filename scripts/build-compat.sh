#!/usr/bin/env bash
# Run from the repository root on a Linux x64 Docker host.
set -euo pipefail
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p build

# Fetch on the host so the legacy build environment needs no network access.
fetch() {
    curl --retry 3 -fsSL "$1" -o "$work/$2"
    echo "$3  $work/$2" | sha256sum --check -
}

# This CMake distribution runs on the old glibc in manylinux2010.
fetch https://files.pythonhosted.org/packages/35/b3/8e562250a00fbdca503e5102bf607f3e114c6121ec021040c205f34abed2/cmake-3.22.6-py2.py3-none-manylinux_2_5_x86_64.manylinux1_x86_64.whl \
    cmake.whl 680dbab34624154f3ead0959230a096fbaf0261dc87196bbdf983d9290ca9dc2
unzip -q "$work/cmake.whl" 'cmake/data/*' -d "$work"
# Restore the Perl modules omitted from the minimal CentOS 6 image for OpenSSL's Configure.
fetch https://www.cpan.org/src/5.0/perl-5.10.1.tar.gz \
    perl.tar.gz cb7f26ea4b2b28d6644354d87a269d01cac1b635287dae64e88eeafa24b44f35
fetch https://vault.centos.org/6.10/os/x86_64/Packages/perl-Time-Piece-1.15-144.el6.x86_64.rpm \
    time-piece.rpm f20470ea527786595ca3bac62738004840d85ce8d1fa112a91f17d9a3cfb163b
fetch https://dist.libuv.org/dist/v1.44.2/libuv-v1.44.2.tar.gz \
    libuv.tar.gz ccfcdc968c55673c6526d8270a9c8655a806ea92468afcbcabc2b16040f03cb4
fetch https://github.com/openssl/openssl/releases/download/openssl-3.5.9/openssl-3.5.9.tar.gz \
    openssl.tar.gz 603f5602e2eef00d77fbd429d34dcd5822bb301757a1bc9cdb24c670f1eb859a

docker run --rm -i --platform linux/amd64 --network none \
    -v "$PWD:/src:ro" -v "$work:/inputs:ro" -v "$PWD/build:/output" \
    quay.io/pypa/manylinux2010_x86_64@sha256:3b5eb5ab9bc73b93740ae4eda9962078951cd3bb7efe837b770360e78c7366fb /bin/bash -e <<'BUILD'
export PATH="/inputs/cmake/data/bin:/opt/rh/devtoolset-8/root/usr/bin:$PATH"
export CC=gcc CXX=g++
jobs=$(nproc)
mkdir -p /tmp/deps/lib /tmp/deps/include /tmp/uv /tmp/openssl
cd /tmp/uv
tar -xzf /inputs/libuv.tar.gz --strip-components=1
sh autogen.sh
./configure --disable-shared
make -j"$jobs"
cp -r include /tmp/deps/
cp .libs/libuv.a /tmp/deps/lib/

cd /tmp/openssl
rpm -i /inputs/time-piece.rpm
tar -xzf /inputs/perl.tar.gz -C /tmp perl-5.10.1/lib
export PERL5LIB=/tmp/perl-5.10.1/lib
tar -xzf /inputs/openssl.tar.gz --strip-components=1
./config no-shared no-dso no-module no-tests no-asm no-zlib no-apps no-docs no-autoload-config
make -j"$jobs" build_libs
cp -r include /tmp/deps/
cp libssl.a libcrypto.a /tmp/deps/lib/

cmake -S /src -B /tmp/build -DCMAKE_BUILD_TYPE=Release -DXMRIG_DEPS=/tmp/deps -DOPENSSL_USE_STATIC_LIBS=ON
cmake --build /tmp/build --parallel "$jobs"
# Exercise the legacy loader before running integration tests on the host.
cd /tmp/build
./xmrig-proxy --version
./xmrig-proxy -c /src/src/config.json --no-color --dry-run
cp /tmp/build/{xmrig-proxy,native-target-tests,ip-ban-tests} /output/
BUILD
