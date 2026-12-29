#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# Test the native OpenWrt core layout: no runner rustup is needed.
CORE="$WORK/core"
mkdir -p "$CORE/include" "$CORE/tools/rust"
: >"$CORE/include/rust-values.mk"
: >"$CORE/tools/rust/Makefile"
(
    cd "$CORE"
    GITHUB_WORKSPACE="$WORK" bash "$ROOT/.github/scripts/prepare-rust.sh"
)

# Extract only the production migration function; do not execute package downloads.
sed -n '/^MIGRATE_RUST_PACKAGE_HELPERS() {/,/^}/p' \
    "$ROOT/Scripts/Packages.sh" >"$WORK/migrate-function.sh"
[[ -s "$WORK/migrate-function.sh" ]]
source "$WORK/migrate-function.sh"

mkdir -p "$WORK/package/auto/src" "$WORK/package/vendor/src/vendor" \
    "$WORK/feeds/packages/net/runtime"
cat >"$WORK/package/auto/Makefile" <<'EOF'
include $(TOPDIR)/feeds/packages/lang/rust/rust-package.mk
PKG_BUILD_DEPENDS:=rust/host +libfoo
PKG_INSTALL_DEPENDS:=$(RUST_ARCH_DEPENDS)
EOF
: >"$WORK/package/auto/src/Cargo.lock"

cat >"$WORK/package/vendor/Makefile" <<'EOF'
include $(TOPDIR)/feeds/packages/lang/rust/rust-package.mk
PKG_BUILD_DEPENDS:=rust/host
PKG_INSTALL_DEPENDS:=$(RUST_ARCH_DEPENDS)
EOF
: >"$WORK/package/vendor/src/Cargo.lock"

cat >"$WORK/feeds/packages/net/runtime/Makefile" <<'EOF'
PKG_BUILD_DEPENDS:=rust/host
EOF

cd "$WORK"
MIGRATE_RUST_PACKAGE_HELPERS

grep -Fq 'include $(TOPDIR)/include/rust-package.mk' package/auto/Makefile
grep -Fq 'PKG_BUILD_DEPENDS:=+libfoo' package/auto/Makefile
grep -Fq 'PKG_INSTALL_DEPENDS:=$(RUST_PKG_DEPENDS)' package/auto/Makefile
grep -Fq 'CARGO_PKG_ARGS:=--locked' package/auto/Makefile
! grep -Fq 'feeds/packages/lang/rust/' package/auto/Makefile

grep -Fq 'include $(TOPDIR)/include/rust-package.mk' package/vendor/Makefile
grep -Fq 'PKG_INSTALL_DEPENDS:=$(RUST_PKG_DEPENDS)' package/vendor/Makefile
! grep -Fq 'CARGO_PKG_ARGS:=--locked' package/vendor/Makefile
! grep -Fq 'rust/host' package/vendor/Makefile

! grep -Fq 'rust/host' feeds/packages/net/runtime/Makefile
echo "PASS: core Rust layout, helper migration, package dependencies and Cargo.lock handling"

find package feeds -type f -name Makefile -print0 | sort -z | xargs -0 sha256sum >"$WORK/before.sha256"
MIGRATE_RUST_PACKAGE_HELPERS
find package feeds -type f -name Makefile -print0 | sort -z | xargs -0 sha256sum >"$WORK/after.sha256"
cmp "$WORK/before.sha256" "$WORK/after.sha256"
echo "PASS: Rust helper migration is idempotent"
