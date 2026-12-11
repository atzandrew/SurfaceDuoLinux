#!/bin/bash
# SPDX-License-Identifier: MIT
# RAM-boot a test image from fastboot and check the display clocks at once.
# If DSI0's byte clock is not on its PHY PLL (the cause of the left panel
# flashing on 7.3), reboot straight back to fastboot without waiting.
#
# usage: test-boot.sh <boot.img>   (Duo must already be in fastboot)
IMG=$1
[ -f "$IMG" ] || { echo "usage: test-boot.sh <boot.img>"; exit 1; }
KH=$(mktemp)
trap 'rm -f "$KH"' EXIT
S="ssh -o UserKnownHostsFile=$KH -o StrictHostKeyChecking=accept-new -o BatchMode=yes -o ConnectTimeout=3 -o LogLevel=ERROR root@10.66.0.1"

fastboot devices | grep -q fastboot || { echo "Duo is not in fastboot"; exit 1; }
fastboot --set-active=a >/dev/null 2>&1
fastboot boot "$IMG" 2>&1 | tail -1

for i in $(seq 1 40); do
  timeout 2 bash -c 'exec 3<>/dev/tcp/10.66.0.1/22' 2>/dev/null && break
  sleep 0.5
done

P=$(timeout 5 $S 'cat /sys/kernel/debug/clk/disp_cc_mdss_byte0_clk_src/clk_parent' 2>/dev/null)
echo "byte0 parent: ${P:-<no answer>}"

timeout 10 $S '
  uname -r
  grep dsi_isr /proc/interrupts
  echo "dsi errors: $(dmesg | grep -c dsi_err_worker)"
  for c in disp_cc_mdss_byte0_clk_src disp_cc_mdss_pclk0_clk_src disp_cc_mdss_byte1_clk_src \
           disp_cc_mdss_pclk1_clk_src dsi0vco_clk dsi1vco_clk \
           disp_cc_mdss_byte0_intf_clk disp_cc_mdss_byte1_intf_clk; do
    echo "$c parent=$(cat /sys/kernel/debug/clk/$c/clk_parent 2>/dev/null) rate=$(cat /sys/kernel/debug/clk/$c/clk_rate)"
  done
  dmesg | grep -iE "re-applying|not the PHY PLL|imbalance"' 2>&1

if [ "$P" != "dsi0_phy_pll_out_byteclk" ]; then
  echo "BAIL: DSI0 is not on its PLL, rebooting to fastboot"
  timeout 5 $S '(sleep 1; reboot -f) >/dev/null 2>&1 &' 2>/dev/null
  exit 2
fi
echo "OK: DSI0 on its PLL"
