#!/usr/bin/env bash
# Lab 2 · web01: servidor web de la DMZ amb una configuració prudent.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

if ! command -v nginx > /dev/null || ! command -v sshd > /dev/null; then
  apt-get update -q
  apt-get -y -q install nginx openssh-server
fi

cat > /etc/nginx/conf.d/00-seguretat.conf <<'NGX'
add_header X-Content-Type-Options nosniff always;
add_header X-Frame-Options DENY always;
NGX
# No anunciar la versió: nginx.conf porta la directiva (a Ubuntu 26.04, `server_tokens build;`).
sed -i -E 's/^(\s*)#?\s*server_tokens\s+\w+;.*/\1server_tokens off;/' /etc/nginx/nginx.conf
grep -qE '^\s*server_tokens off;' /etc/nginx/nginx.conf || echo "server_tokens off;" >> /etc/nginx/conf.d/00-seguretat.conf
echo "<h1>web01 · DMZ de empresa.lab</h1>" > /var/www/html/index.html
# Si el nucli no té IPv6 (passa en alguns entorns niuats), Nginx no pot escoltar a [::]:80.
[ -e /proc/net/if_inet6 ] || sed -i '/listen \[::\]:80/d' /etc/nginx/sites-available/default

nginx -t   # valida abans de recarregar
systemctl enable --now nginx ssh
systemctl reload nginx
ss -tlnp | grep -E ':(22|80)\b'
