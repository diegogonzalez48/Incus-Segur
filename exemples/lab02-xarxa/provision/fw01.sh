#!/usr/bin/env bash
# Lab 2 · fw01: encaminador i tallafocs amb nftables (dins d'un contenidor sense privilegis).
# Política: tot el que no està permès explícitament es descarta (i es registra).
#   LAN → DMZ: SSH, HTTP, HTTPS i ping
#   WAN → DMZ: només HTTP i HTTPS
#   WAN → LAN i DMZ → LAN: res (només respostes de connexions ja establertes)
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

# Els noms poden canviar segons la imatge: les interfícies es troben per l'adreça IP.
interficie() { ip -o -4 addr show | awk -v ip="$1" '$4 ~ "^"ip"/" {print $2; exit}'; }
WAN=$(interficie 10.0.0.2)
LAN=$(interficie 192.168.10.1)
DMZ=$(interficie 172.16.0.1)
GESTIO=$(ip -o -4 route show default | awk '{print $5; exit}')   # lab2-gestio (NAT d'Incus)
for var in WAN LAN DMZ GESTIO; do
  [ -n "${!var}" ] || { echo "No s'ha trobat la interfície $var"; exit 1; }
  echo "$var = ${!var}"
done

command -v nft > /dev/null || { apt-get update -q; apt-get -y -q install nftables; }

# Encaminament entre interfícies. És una opció del nucli per espai de noms de xarxa:
# el contenidor la pot canviar sense afectar l'amfitrió.
echo "net.ipv4.ip_forward = 1" > /etc/sysctl.d/60-encaminament.conf
sysctl -q -p /etc/sysctl.d/60-encaminament.conf

cat > /etc/nftables.conf <<NFT
#!/usr/sbin/nft -f
flush ruleset

define WAN = "$WAN"
define LAN = "$LAN"
define DMZ = "$DMZ"
define GESTIO = "$GESTIO"

table inet filtre {
  chain input {
    type filter hook input priority filter; policy drop;
    ct state established,related accept
    ct state invalid drop
    iif "lo" accept
    iifname \$LAN tcp dport 22 accept comment "Administració des de la LAN"
    icmp type echo-request limit rate 5/second accept
    limit rate 10/minute log prefix "fw01 INPUT descartat: "
  }

  chain forward {
    type filter hook forward priority filter; policy drop;
    ct state established,related accept
    ct state invalid drop
    iifname \$LAN oifname \$DMZ tcp dport { 22, 80, 443 } accept
    iifname \$LAN oifname \$DMZ icmp type echo-request accept
    iifname \$WAN oifname \$DMZ tcp dport { 80, 443 } accept
    limit rate 10/minute log prefix "fw01 FORWARD descartat: "
  }

  chain output {
    type filter hook output priority filter; policy accept;
  }
}
NFT

nft -c -f /etc/nftables.conf   # comprova la sintaxi abans d'aplicar
systemctl enable nftables
systemctl restart nftables
nft list ruleset
