#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

#安装和更新软件包
UPDATE_PACKAGE() {
	local PKG_NAME=$1
	local PKG_REPO=$2
	local PKG_BRANCH=$3
	local PKG_SPECIAL=$4
	local PKG_LIST=("$PKG_NAME" $5)  # 第5个参数为自定义名称列表
	local REPO_NAME=${PKG_REPO#*/}
	local REPO_PATH="./package/$REPO_NAME"

	echo " "

	# 删除本地可能存在的不同名称的软件包
	for NAME in "${PKG_LIST[@]}"; do
		# 查找匹配的目录
		echo "Search directory: $NAME"
		local FOUND_DIRS=$(find ./feeds/luci/ ./feeds/packages/ -maxdepth 3 -type d -iname "*$NAME*" 2>/dev/null)

		# 删除找到的目录
		if [ -n "$FOUND_DIRS" ]; then
			while read -r DIR; do
				rm -rf "$DIR"
				echo "Delete directory: $DIR"
			done <<< "$FOUND_DIRS"
		else
			echo "Not fonud directory: $NAME"
		fi
	done

	# 克隆 GitHub 仓库
	git clone --depth=1 --single-branch --branch $PKG_BRANCH "https://github.com/$PKG_REPO.git" $REPO_PATH
	if [ -d "$REPO_PATH/.git" ]; then
		echo "Fetched $PKG_REPO@$PKG_BRANCH: $(git -C "$REPO_PATH" rev-parse --short HEAD)"
	fi

	# 处理克隆的仓库
	if [[ "$PKG_SPECIAL" == "pkg" ]]; then
		# Stage extracted packages outside ./package first. Some upstream
		# repositories contain a package directory with the same name as the
		# repository itself (for example luci-theme-vantage). Copying directly
		# into ./package nests it under the clone, and the cleanup below would
		# then delete the staged package together with the clone.
		local STAGE_DIR
		local PACKAGE_DIR
		local PACKAGE_NAME
		local FOUND_PACKAGE=0
		STAGE_DIR="$(mktemp -d)"
		while IFS= read -r -d '' PACKAGE_DIR; do
			[[ -f "$PACKAGE_DIR/Makefile" ]] || continue
			cp -a "$PACKAGE_DIR" "$STAGE_DIR/"
		done < <(find "$REPO_PATH" -mindepth 1 -maxdepth 3 -type d -iname "*$PKG_NAME*" -prune -print0)
		rm -rf "$REPO_PATH"
		for PACKAGE_DIR in "$STAGE_DIR"/*; do
			[[ -d "$PACKAGE_DIR" && -f "$PACKAGE_DIR/Makefile" ]] || continue
			PACKAGE_NAME="${PACKAGE_DIR##*/}"
			rm -rf "./package/$PACKAGE_NAME"
			mv "$PACKAGE_DIR" "./package/$PACKAGE_NAME"
			echo "Staged package: $PACKAGE_NAME"
			FOUND_PACKAGE=1
		done
		rm -rf "$STAGE_DIR"
		if [[ "$FOUND_PACKAGE" -eq 0 ]]; then
			echo "Error: no package directories matched $PKG_NAME in $PKG_REPO" >&2
			return 1
		fi
	fi
}

# 调用示例
# UPDATE_PACKAGE "OpenAppFilter" "destan19/OpenAppFilter" "master" "" "custom_name1 custom_name2"
# UPDATE_PACKAGE "open-app-filter" "destan19/OpenAppFilter" "master" "" "luci-app-appfilter oaf" 这样会把原有的open-app-filter，luci-app-appfilter，oaf相关组件删除，不会出现coremark错误。

# UPDATE_PACKAGE "包名" "项目地址" "项目分支" "pkg，可选，从大杂烩中单独提取包名插件"
UPDATE_PACKAGE "argon" "sbwml/luci-theme-argon" "openwrt-25.12"
UPDATE_PACKAGE "aurora" "eamonxg/luci-theme-aurora" "master"
UPDATE_PACKAGE "aurora-config" "eamonxg/luci-app-aurora-config" "master"
UPDATE_PACKAGE "fluent" "LazuliKao/luci-theme-fluent" "main"
UPDATE_PACKAGE "footstrap" "VizzleTF/luci-theme-footstrap" "main"
UPDATE_PACKAGE "kucat" "sirpdboy/luci-theme-kucat" "master"
UPDATE_PACKAGE "kucat-config" "sirpdboy/luci-app-kucat-config" "master"
UPDATE_PACKAGE "shadcn" "eamonxg/luci-theme-shadcn" "main"
UPDATE_PACKAGE "vantage" "anothaDev/luci-theme-vantage" "main" "pkg"

UPDATE_PACKAGE "momo" "nikkinikki-org/OpenWrt-momo" "main"
UPDATE_PACKAGE "nikki" "nikkinikki-org/OpenWrt-nikki" "main"
UPDATE_PACKAGE "openclash" "vernesong/OpenClash" "dev" "pkg"
UPDATE_PACKAGE "passwall" "Openwrt-Passwall/openwrt-passwall" "main" "pkg"
UPDATE_PACKAGE "passwall2" "Openwrt-Passwall/openwrt-passwall2" "main" "pkg"

UPDATE_PACKAGE "easytier" "EasyTier/luci-app-easytier" "main"
UPDATE_PACKAGE "luci-app-vnt2cli" "weicaixian86/luci-app-vnt2cli" "main" "pkg"

# 确认 Vantage 两个包已从上游仓库正确拆分到 package/ 根目录。
for REQUIRED_PACKAGE in luci-theme-vantage luci-app-vantage luci-app-vnt2cli; do
	if [ ! -f "./package/$REQUIRED_PACKAGE/Makefile" ]; then
		echo "Error: required package was not staged correctly: $REQUIRED_PACKAGE" >&2
		exit 1
	fi
done
UPDATE_PACKAGE "qmodem" "FUjr/QModem" "main"
UPDATE_PACKAGE "viking" "VIKINGYFY/packages" "main" "" "axonhub diskmanager gecoosac miniupnpd sing-box luci-app-homeproxy luci-app-timewol luci-app-upnp luci-app-wolplus luci-app-wolultra"

UPDATE_PACKAGE "diskman" "sbwml/luci-app-diskman" "main"
UPDATE_PACKAGE "mosdns" "sbwml/luci-app-mosdns" "v5" "" "v2dat"
UPDATE_PACKAGE "openlist2" "sbwml/luci-app-openlist2" "main"
UPDATE_PACKAGE "qbittorrent" "sbwml/luci-app-qbittorrent" "master" "" "qt6base qt6tools rblibtorrent"
UPDATE_PACKAGE "quickfile" "sbwml/luci-app-quickfile" "main"

UPDATE_PACKAGE "ddns-go" "sirpdboy/luci-app-ddns-go" "main"
UPDATE_PACKAGE "netspeedtest" "sirpdboy/netspeedtest" "main" "" "homebox ookla-speedtest"
UPDATE_PACKAGE "netwizard" "sirpdboy/luci-app-netwizard" "main"
UPDATE_PACKAGE "timecontrol" "sirpdboy/luci-app-timecontrol" "main"

UPDATE_PACKAGE "natmapt" "muink/openwrt-natmapt" "master"
UPDATE_PACKAGE "stuntman" "muink/openwrt-stuntman" "master"
UPDATE_PACKAGE "luci-app-natmapt" "muink/luci-app-natmapt" "master"

UPDATE_PACKAGE "airpi3000m-fancontrol" "LianXia233/luci-app-airpi3000m-fancontrol" "main"
UPDATE_PACKAGE "chfs" "LianXia233/luci-app-chfs" "main"
UPDATE_PACKAGE "fm350" "LianXia233/luci-app-fm350" "main"
UPDATE_PACKAGE "h5000m-netmode" "LianXia233/luci-app-h5000m-netmode" "main"
UPDATE_PACKAGE "mt5700" "LianXia233/luci-app-mt5700" "main"
UPDATE_PACKAGE "mt5700m" "LianXia233/luci-app-mt5700m" "main"
UPDATE_PACKAGE "netmonitor" "LianXia233/luci-app-netmonitor" "main"
UPDATE_PACKAGE "qmodem-generic" "LianXia233/luci-app-qmodem-generic" "main"

# Migrate imported packages to the OpenWrt core Rust helper layout.
MIGRATE_RUST_PACKAGE_HELPERS() {
	local makefile
	while IFS= read -r -d '' makefile; do
		if grep -Fq 'feeds/packages/lang/rust/rust-package.mk' "$makefile"; then
			# Dynamic Rust binaries also need the target libstd package.
			sed -i "s/\$(RUST_ARCH_DEPENDS)/\$(RUST_PKG_DEPENDS)/g" "$makefile"
			# Lock registry resolution when Cargo.lock exists but no vendor tree.
			if [[ -f ${makefile%/*}/src/Cargo.lock && ! -d ${makefile%/*}/src/vendor ]] && ! grep -q '^CARGO_PKG_ARGS' "$makefile"; then
				sed -i '/^include .*rust-package\.mk$/a CARGO_PKG_ARGS:=--locked' "$makefile"
			fi
		fi
		sed -i \
			-e "s|\$(TOPDIR)/feeds/packages/lang/rust/rust-package.mk|\$(TOPDIR)/include/rust-package.mk|g" \
			-e "s|\$(TOPDIR)/feeds/packages/lang/rust/rust-host-build.mk|\$(TOPDIR)/include/rust-host-build.mk|g" \
			-e "s|\$(TOPDIR)/feeds/packages/lang/rust/rust-values.mk|\$(TOPDIR)/include/rust-values.mk|g" \
			-e '/^PKG_BUILD_DEPENDS:=rust\/host$/d' \
			-e 's|^PKG_BUILD_DEPENDS:=rust/host[[:blank:]]\+|PKG_BUILD_DEPENDS:=|' \
			"$makefile"
	done < <(find ./package ./feeds -type f -name Makefile -exec grep -lZF \
		-e 'feeds/packages/lang/rust/' -e 'PKG_BUILD_DEPENDS:=rust/host' {} +)
}
MIGRATE_RUST_PACKAGE_HELPERS

#更新软件包版本
UPDATE_VERSION() {
	local PKG_NAME=$1
	local PKG_MARK=${2:-false}
	local PKG_FILES=$(find ./package/ ./feeds/packages/ -maxdepth 3 -type f -wholename "*/$PKG_NAME/Makefile")

	if [ -z "$PKG_FILES" ]; then
		echo "$PKG_NAME not found!"
		return
	fi

	echo -e "\n$PKG_NAME version update has started!"

	for PKG_FILE in $PKG_FILES; do
		local PKG_REPO=$(grep -Po "PKG_SOURCE_URL:=https://.*github.com/\K[^/]+/[^/]+(?=.*)" $PKG_FILE)
		local PKG_TAG=$(curl -sL "https://api.github.com/repos/$PKG_REPO/releases" | jq -r "map(select(.prerelease == $PKG_MARK)) | first | .tag_name")

		local OLD_VER=$(grep -Po "PKG_VERSION:=\K.*" "$PKG_FILE")
		local OLD_URL=$(grep -Po "PKG_SOURCE_URL:=\K.*" "$PKG_FILE")
		local OLD_FILE=$(grep -Po "PKG_SOURCE:=\K.*" "$PKG_FILE")
		local OLD_HASH=$(grep -Po "PKG_HASH:=\K.*" "$PKG_FILE")

		local PKG_URL=$([[ "$OLD_URL" == *"releases"* ]] && echo "${OLD_URL%/}/$OLD_FILE" || echo "${OLD_URL%/}")

		local NEW_VER=$(echo $PKG_TAG | sed -E 's/[^0-9]+/\./g; s/^\.|\.$//g')
		local NEW_URL=$(echo $PKG_URL | sed "s/\$(PKG_VERSION)/$NEW_VER/g; s/\$(PKG_NAME)/$PKG_NAME/g")
		local NEW_HASH=$(curl -sL "$NEW_URL" | sha256sum | cut -d ' ' -f 1)

		echo "old version: $OLD_VER $OLD_HASH"
		echo "new version: $NEW_VER $NEW_HASH"

		if [[ "$NEW_VER" =~ ^[0-9].* ]] && dpkg --compare-versions "$OLD_VER" lt "$NEW_VER"; then
			sed -i "s/PKG_VERSION:=.*/PKG_VERSION:=$NEW_VER/g" "$PKG_FILE"
			sed -i "s/PKG_HASH:=.*/PKG_HASH:=$NEW_HASH/g" "$PKG_FILE"
			echo "$PKG_FILE version has been updated!"
		else
			echo "$PKG_FILE version is already the latest!"
		fi
	done
}

#UPDATE_VERSION "软件包名" "测试版，true，可选，默认为否"
#UPDATE_VERSION "sing-box"

#引入私有扩展脚本
if [ -f "$GITHUB_WORKSPACE/Scripts/PRIVATE.sh" ]; then
	source "$GITHUB_WORKSPACE/Scripts/PRIVATE.sh"
fi
