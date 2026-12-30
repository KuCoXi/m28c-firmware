# Cudy TR3000 v1 固件（114M 布局，精简旁路由版）

ImmortalWrt 25.12 自编译，只做一件事：USB 模组收短信、Server酱转发微信，
外加 DDNSTO 远程管理。没用的全去掉。

- 设备：Cudy TR3000 v1 128M（MT7981B），已刷 fry2022 中文三分区 DHCP U-Boot
- 布局：**maximum-114m** 专用（ubi 0x5c0000 + 114M，三卷 kernel/rootfs/rootfs_data）
- 不要刷：官方 ubootmod 的 .itb、256M 版、122M 布局固件，结构/大小都不对
- 编译：Actions 页手动 Run workflow（build-tr3000.yml），成功后自动发 Release
- 刷机：断电按住 Reset 通电进 U-Boot 网页（192.168.1.1），布局选 **maximum-114m**，
  上传 `*cudy_tr3000-v1*squashfs-sysupgrade.bin`。切换布局会重建 ubi，配置全清；
  刷前备份 Factory 分区（Wi-Fi 校准 + MAC）

## 精简内容

- 主题：LuCI 自带 bootstrap（最小），无第三方主题、无 HTTPS
- WiFi：驱动 + 固件 + wpad 全部去掉。以后想要 WiFi 需重刷带驱动固件；
  有线 U-Boot 网页恢复不受影响
- 去掉：ZeroTier、luci-app-wechatpush（与 sms-forwarder-next Server酱重复）、
  防火墙/NAT、dnsmasq、odhcpd、USB 存储/文件系统、nano/htop/sftp 等
- 保留：LuCI 中文、QModem 全家桶 + sms-forwarder-next、DDNSTO、ttyd、
  全套 USB 模组驱动（QMI/MBIM/NCM/ECM/RNDIS + option/qualcomm 串口）

## 旁路由模式（首次启动默认）

- 两个网口桥接成交换机，任意一口接上级路由器 LAN 即可
- br-lan 固定静态地址 `192.168.123.99/24`，网关和 DNS 指向级
  `192.168.123.1`（M28C）；不发 DHCP、不做 NAT
- 管理入口：浏览器开 `http://192.168.123.99` 进 LuCI，或 DDNSTO 后台
- root 空密码，LuCI 中文

## 短信转发

- 模组默认关拨号（enable_dial=0），不建蜂窝上网接口、不抢默认路由，
  只收短信；QModem 端口规则已修正 2c7c:0801 加入 interface 1.10，
  RG520N-EU 可直接识别
- sms-forwarder-next + qmodem-smsd 默认启用，Server酱实例已预置
  （modem_cfg=1_1，SendKey 留空）。刷完只需在 LuCI -> QModem -> SMS Forwarder
  点实例 Configure 填入 Server酱 Token（SendKey），保存应用即可；
  若模组段名不是 1_1，在该页下拉改选实际模组
