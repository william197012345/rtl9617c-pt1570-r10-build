#!/usr/bin/env bash
# ============================================================================
# defconfig 之后的守门人：种子里的每一项都必须原样活下来
#
#   bash scripts/verify-config.sh build/seed.config openwrt/.config
#
# 为什么需要：make defconfig 会按依赖关系重新解算所有符号，依赖没满足、符号名写错、
# 或者某个包被别的包冲突掉，都会被「静默」改成 n —— 结果是编译成功、固件里没插件。
# 这个脚本把它变成显式失败。
# ============================================================================
set -euo pipefail

SEED="${1:-build/seed.config}"
FINAL="${2:-.config}"

[ -f "$SEED" ]  || { echo "ERROR: 找不到种子文件 $SEED" >&2; exit 1; }
[ -f "$FINAL" ] || { echo "ERROR: 找不到 $FINAL" >&2; exit 1; }

ok=0
fail=0

while IFS= read -r line; do
  case "$line" in
    '# CONFIG_'*' is not set')
      key=${line#'# '}
      key=${key%' is not set'}
      if grep -qxF "${key}=y" "$FINAL"; then
        echo "::error::${key} 被意外打开（种子要求关闭）"
        fail=$((fail + 1))
      fi
      ;;
    '#'*|'')
      continue
      ;;
    CONFIG_*=y)
      key=${line%=y}
      if grep -qxF "$line" "$FINAL"; then
        ok=$((ok + 1))
      else
        echo "::error::${key} 在 defconfig 后被裁掉（依赖没满足 / 符号名写错 / 被别的包冲突）"
        fail=$((fail + 1))
      fi
      ;;
    CONFIG_*=n)
      key=${line%=n}
      if grep -qxF "${key}=y" "$FINAL"; then
        echo "::error::${key} 被意外打开（种子要求关闭）"
        fail=$((fail + 1))
      fi
      ;;
    CONFIG_*=\"\")
      # 例如 CONFIG_TARGET_DEVICE_PACKAGES_...=""：允许 defconfig 原样保留或归一化；不做断言
      ;;
  esac
done < "$SEED"

echo ""
echo "===== 校验结果：$ok 项通过，$fail 项失败 ====="
echo "--- 目标机型 ---"
grep -E '^CONFIG_TARGET_(taurus_generic_DEVICE_|DEVICE_taurus_generic_DEVICE_)[^=]+=y$' "$FINAL" || true
echo "--- 关键插件 ---"
grep -E '^CONFIG_PACKAGE_(luci-app-passwall|luci-app-openclash|openclash-core-meta|luci-app-store|luci-app-adguardhome|adguardhome|zerotier|luci-app-upnp|luci-app-ddns|luci-app-diskman|luci-app-ttyd|luci-app-rtl9617c-pon|luci-app-rtl9617c-pe|luci-app-rtl9617c-qos-v2|luci-app-rtl9617c-iptv-v2|luci-app-rtl9617c-status-temp)[= ]' "$FINAL" || true

if [ "$fail" -gt 0 ]; then
  echo ""
  echo "有项目被裁掉，编译会出一个缺插件的固件 —— 已中止。"
  echo "排查顺序："
  echo "  1. 包名是否真的存在于当前 feeds（./scripts/feeds list -n | grep 包名）"
  echo "  2. 该包的 DEPENDS 里是否有当前 target 不提供的项（例如 RTL9617C 子模块没初始化）"
  echo "  3. CONFIG_PACKAGE_xxx_INCLUDE_yyy 这类子开关名是否随上游改过"
  exit 1
fi

echo "全部通过，开始编译。"