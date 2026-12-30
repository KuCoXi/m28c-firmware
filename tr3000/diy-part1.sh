#!/bin/bash
# diy-part1: feeds update 之前执行，追加第三方 feed
set -e
cd "$1"  # immortalwrt 源码目录

# QModem 官方 feed
grep -q '^src-git qmodem ' feeds.conf.default || \
  echo 'src-git qmodem https://github.com/FUjr/QModem.git;main' >> feeds.conf.default

# DDNSTO: linkease nas + nas_luci feed
grep -q '^src-git nas ' feeds.conf.default || \
  echo 'src-git nas https://github.com/linkease/nas-packages.git;master' >> feeds.conf.default
grep -q '^src-git nas_luci ' feeds.conf.default || \
  echo 'src-git nas_luci https://github.com/linkease/nas-packages-luci.git;main' >> feeds.conf.default

echo "feeds.conf.default 追加完成:"
grep -E '^(src-git qmodem|src-git nas)' feeds.conf.default
