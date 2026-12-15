#!/usr/bin/env bash

source /etc/os-release

case "$ID" in
    nixos) icon="" ;;
    arch) icon="" ;;
    artix) icon="" ;;
    manjaro) icon="" ;;
    endeavouros) icon="" ;;
    cachyos) icon="" ;;
    *) icon="" ;;
esac

fw="inactive"
for s in ufw firewalld nftables; do
    systemctl is-active --quiet "$s" && { fw="$s"; break; }
done

kernel=$(uname -r)
user=$(whoami)
uptime_value=$(uptime -p | sed 's/^up //')
ram=$(free -h | awk '/^Mem:/ {print $3 " / " $2}')
disk=$(df -h / | awk 'NR==2 {print $4 " free / " $2}')
tooltip="$icon  ${NAME}\n  ${kernel}\n  ${user}\n󱨑  Firewall: ${fw}\n󰅐  Uptime: ${uptime_value}\n󰍛  RAM: ${ram}\n󰋊  Disk /: ${disk}"

printf '{"text":"%s","tooltip":"%s"}\n' "$icon" "$tooltip"
