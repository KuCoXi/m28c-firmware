# MangoPi M28C ImmortalWrt 25.12 固件

GitHub Actions 编译：ImmortalWrt 官方源码 openwrt-25.12 分支，M28C 默认配置 + QModem + dockerd/luci-app-dockerman + ttyd/luci-app-ttyd 编入固件。MaoFan 主题、adb 等其余软件刷机后后期安装。

- 设备：Widora MangoPi M28C（RK3528），TF 卡启动
- 模组：Quectel RM502Q-AE，QModem 管理；IP passthrough 走 SimpleAdmin（USB 模式 + 锁定下游 WAN MAC）
- 编译：Actions 页手动 Run workflow（build-m28c.yml）
- 发布：以后每次编译成功都自动发布 GitHub Release，附件包含 sysupgrade 固件和 sha256sums；Actions artifact 同时保留
- 刷机：优先下载 Release 的 sysupgrade 包，在 LuCI「系统 → 备份/升级」上传并保留配置；首次刷机先备份现卡整卡镜像，新固件写另一张卡测试，旧卡保留随时换回
- 首次启动：LAN 默认 192.168.1.1，按拓扑改地址、开 Wi-Fi AP 维护路径、装 SimpleAdmin 控制台
