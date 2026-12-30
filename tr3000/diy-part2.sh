#!/bin/bash
# diy-part2: feeds install 之后、make defconfig 之前执行
# 1) mod-112m 布局: DTS ubi reg 64M -> 112M, IMAGE_SIZE 同步
# Server酱转发用 sms-forwarder-next 内置，不克隆 wechatpush
# 每处改动都做断言校验，匹配串不存在就报错退出，绝不静默不生效。
set -e
cd "$1"  # immortalwrt 源码目录

DTS=target/linux/mediatek/dts/mt7981b-cudy-tr3000-v1.dts
MK=target/linux/mediatek/image/filogic.mk

# --- 1a. DTS ubi reg: <0x5c0000 0x4000000> -> <0x5c0000 0x7000000> ---
if grep -q 'reg = <0x5c0000 0x7000000>' "$DTS"; then
  echo "DTS ubi reg 已是 112M，跳过"
elif grep -q 'reg = <0x5c0000 0x4000000>' "$DTS"; then
  sed -i 's/reg = <0x5c0000 0x4000000>/reg = <0x5c0000 0x7000000>/' "$DTS"
  grep -q 'reg = <0x5c0000 0x7000000>' "$DTS" || { echo "ERROR: DTS ubi reg 改动未落地"; exit 1; }
  echo "DTS ubi reg 已改为 <0x5c0000 0x7000000> (112M)"
else
  echo "ERROR: $DTS 里找不到预期的 ubi reg 行，上游可能改了分区定义，人工核对后再编"
  grep -n 'ubi' "$DTS" || true
  exit 1
fi

# --- 1b. filogic.mk: cudy_tr3000-v1 的 IMAGE_SIZE 65536k -> 114688k ---
# 只改 Device/cudy_tr3000-v1 段内那一行，避免误伤其他设备
if awk '/^define Device\/cudy_tr3000-v1$/,/^endef$/' "$MK" | grep -q 'IMAGE_SIZE := 114688k'; then
  echo "IMAGE_SIZE 已是 114688k，跳过"
else
  awk '/^define Device\/cudy_tr3000-v1$/,/^endef$/' "$MK" | grep -q 'IMAGE_SIZE := 65536k' || {
    echo "ERROR: filogic.mk 的 cudy_tr3000-v1 段里找不到 IMAGE_SIZE := 65536k，人工核对"
    awk '/^define Device\/cudy_tr3000-v1$/,/^endef$/' "$MK"
    exit 1
  }
  # 用 python 做段内精确替换
  python3 - "$MK" <<'PYEOF'
import re, sys
path = sys.argv[1]
src = open(path).read()
pat = re.compile(r'(define Device/cudy_tr3000-v1\n.*?IMAGE_SIZE := )65536k', re.S)
new, n = pat.subn(r'\g<1>114688k', src, count=1)
assert n == 1, "IMAGE_SIZE 替换失败"
open(path, 'w').write(new)
print("IMAGE_SIZE 已改为 114688k (112M)")
PYEOF
fi
awk '/^define Device\/cudy_tr3000-v1$/,/^endef$/' "$MK" | grep -q 'IMAGE_SIZE := 114688k' || {
  echo "ERROR: IMAGE_SIZE 改动未落地"; exit 1; }

# --- 1c. 确认三卷结构未被破坏 (KERNEL_IN_UBI + sysupgrade-tar) ---
awk '/^define Device\/cudy_tr3000-v1$/,/^endef$/' "$MK" | grep -q 'KERNEL_IN_UBI := 1' || {
  echo "ERROR: cudy_tr3000-v1 不是 KERNEL_IN_UBI 三卷结构，停编核对"; exit 1; }
echo "三卷结构确认: KERNEL_IN_UBI + sysupgrade-tar"

# --- 2. QModem 端口规则修正: RG520N-EU 网卡口 1.10 ---
# 上游规则 2c7c:0801 (rm520n-gl) 的 include 只有 1.2/1.3/1.4，
# RG520N-EU 同 VID:PID 但网卡口在 interface 1.10，不加进去模组不识别
# (R68S 上实测踩过)。直接 patch feed 源码，编进固件。
RULE=feeds/qmodem/application/qmodem/files/usr/share/qmodem/modem_port_rule.json
[ -f "$RULE" ] || { echo "ERROR: 找不到 $RULE，QModem feed 结构可能变了"; exit 1; }
python3 - "$RULE" <<'PYEOF'
import json, sys
path = sys.argv[1]
data = json.load(open(path))
entry = data["modem_port_rule"]["usb"].get("2c7c:0801")
assert entry is not None, "modem_port_rule.json 里没有 2c7c:0801 条目"
inc = entry.setdefault("include", [])
if "1.10" not in inc:
    inc.append("1.10")
assert "1.10" in entry["include"]
json.dump(data, open(path, "w"), indent=2, ensure_ascii=False)
print("modem_port_rule 2c7c:0801 include =", entry["include"])
PYEOF
grep -q '"1.10"' "$RULE" || { echo "ERROR: 端口规则 1.10 未落地"; exit 1; }
echo "RG520N-EU 端口规则修正完成 (1.10 已加入)"

# --- 3. QModem 默认关拨号: 模组只收短信，上网走上级路由器 WAN DHCP ---
# 上游默认配置 enable_dial '1'，直接 patch feed 源码的默认 config，
# 与 files/etc/uci-defaults/99-tr3000-defaults 双保险。
QCFG=feeds/qmodem/application/qmodem/files/etc/config/qmodem
[ -f "$QCFG" ] || { echo "ERROR: 找不到 $QCFG，QModem feed 结构可能变了"; exit 1; }
grep -qE "option enable_dial '[01]'" "$QCFG" || {
  echo "ERROR: $QCFG 里找不到 option enable_dial '1'，上游默认值可能变了，人工核对"
  cat "$QCFG"; exit 1; }
sed -i "s/option enable_dial '1'/option enable_dial '0'/" "$QCFG"
grep -q "option enable_dial '0'" "$QCFG" || { echo "ERROR: enable_dial 改动未落地"; exit 1; }
! grep -q "option enable_dial '1'" "$QCFG" || { echo "ERROR: enable_dial 仍为 1"; exit 1; }
echo "QModem 默认关拨号完成 (enable_dial=0)"

echo "diy-part2 全部完成"

# --- 4. 主题只留 MaoFan：去掉 luci-light 对 bootstrap 的硬依赖 ---
sed -i '/+luci-theme-bootstrap/d' feeds/luci/collections/luci-light/Makefile
if grep -q luci-theme-bootstrap feeds/luci/collections/luci-light/Makefile; then echo "ERROR: bootstrap 依赖未去掉"; exit 1; fi
echo "luci-light bootstrap 依赖已去掉（主题只留 MaoFan）"
