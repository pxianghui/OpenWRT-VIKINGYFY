#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

#移除luci-app-attendedsysupgrade
find ./feeds/luci/collections/ -type f -name "Makefile" -exec sed -i "/attendedsysupgrade/d" {} +
#修改默认主题
find ./feeds/luci/collections/ -type f -name "Makefile" -exec sed -i "s/luci-theme-bootstrap/luci-theme-$WRT_THEME/g" {} +
#修改immortalwrt.lan关联IP
find ./feeds/luci/modules/luci-mod-system/ -type f -name "flash.js" -exec sed -i "s/192\.168\.[0-9]*\.[0-9]*/$WRT_IP/g" {} +
#添加编译日期标识
find ./feeds/luci/modules/luci-mod-status/ -type f -name "10_system.js" -exec sed -i "s/(\(luciversion || ''\))/(\1) + (' \/ $WRT_MARK-$WRT_DATE')/g" {} +

#修改默认WIFI账号密码
WIFI_UC="./package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"
ROUTER_TOOL="./package/emortal/luci-app-router-tool/root/etc/config/router-tool"
for file in "$ROUTER_TOOL" "$WIFI_UC"; do
	[ -f "$file" ] && sed -i "s/ssid '.*'/ssid '$WRT_SSID'/g; s/key '.*'/key '$WRT_WORD'/g" "$file"
done

CFG_FILE="./package/base-files/files/bin/config_generate"
#修改默认IP地址
sed -i "s/192\.168\.[0-9]*\.[0-9]*/$WRT_IP/g" $CFG_FILE
#修改默认主机名
sed -i "s/hostname='.*'/hostname='$WRT_NAME'/g" $CFG_FILE

#配置文件修改
echo "CONFIG_PACKAGE_luci=y" >> ./.config
echo "CONFIG_LUCI_LANG_zh_Hans=y" >> ./.config
echo "CONFIG_PACKAGE_luci-theme-$WRT_THEME=y" >> ./.config
echo "CONFIG_PACKAGE_luci-app-$WRT_THEME=y" >> ./.config
echo "CONFIG_PACKAGE_luci-app-$WRT_THEME-config=y" >> ./.config

#引入私有扩展配置
if [ -f "$GITHUB_WORKSPACE/Config/PRIVATE.txt" ]; then
	echo "Applying private configurations from PRIVATE.txt..."
	cat $GITHUB_WORKSPACE/Config/PRIVATE.txt >> ./.config
fi

#手动调整的插件
if [ -n "$WRT_PACKAGE" ]; then
	echo -e "$WRT_PACKAGE" >> ./.config
fi

# IPQ60xx 专用插件配置：同时应用于 WIFI-YES 和 WIFI-NO 的全部设备配置
if [[ "${WRT_CONFIG^^}" == IPQ60XX-* ]]; then
	IPQ60XX_PACKAGE_CONFIG="$GITHUB_WORKSPACE/Config/IPQ60XX-PACKAGES.txt"
	if [ ! -f "$IPQ60XX_PACKAGE_CONFIG" ]; then
		echo "Error: IPQ60xx package config not found: $IPQ60XX_PACKAGE_CONFIG" >&2
		exit 1
	fi
	echo "Applying shared IPQ60xx package configuration..."
	# Add missing AAC/FLAC encoders, AAC/FLAC/WAV/MKV/WebM muxers and swresample to the FFmpeg feed recipe.
	python3 "$GITHUB_WORKSPACE/Scripts/patch-ffmpeg-components.py" "./feeds/packages/multimedia/ffmpeg"
	cat "$IPQ60XX_PACKAGE_CONFIG" >> ./.config
fi

# Docker CLI 独立打包：阻止 Dockerman / Compose 的 +docker 依赖将 docker=m 提升为 y
if [[ "${WRT_CONFIG^^}" == IPQ60XX-* ]]; then
	DOCKER_OPTIONAL_DEP_FILES=(
		"./feeds/luci/applications/luci-app-dockerman/Makefile"
		"./feeds/packages/utils/docker-compose/Makefile"
	)
	for file in "${DOCKER_OPTIONAL_DEP_FILES[@]}"; do
		if [ ! -f "$file" ]; then
			echo "Error: expected Docker dependency file not found: $file" >&2
			exit 1
		fi
		# Remove only the standalone +docker token. Do not damage +dockerd or +docker-compose.
		sed -i -E 's/(^|[[:space:]])\+docker([[:space:]]|$)/\1\2/g' "$file"
		if grep -Eq '(^|[[:space:]])\+docker([[:space:]]|$)' "$file"; then
			echo "Error: failed to make Docker CLI optional in $file" >&2
			exit 1
		fi
	done

	DOCKERMAN_MAKEFILE="./feeds/luci/applications/luci-app-dockerman/Makefile"
	if ! grep -Fq '+dockerd' "$DOCKERMAN_MAKEFILE" || ! grep -Fq '+docker-compose' "$DOCKERMAN_MAKEFILE"; then
		echo "Error: Dockerman dependencies were damaged; +dockerd and +docker-compose must remain." >&2
		exit 1
	fi

	echo "Docker CLI dependency is optional; Dockerman daemon and Compose dependencies are preserved."
fi

#高通平台调整
DTS_PATH="./target/linux/qualcommax/dts/"
if [[ "${WRT_TARGET^^}" == *"QUALCOMMAX"* ]]; then
	#无WIFI配置调整Q6大小
	if [[ "$WRT_WIFI" == "WIFI-NO" ]]; then
		find $DTS_PATH -type f ! -iname '*nowifi*' -exec sed -i 's/ipq\(6018\|8074\).dtsi/ipq\1-nowifi.dtsi/g' {} +
		echo "qualcommax set up nowifi successfully!"
	fi
fi
