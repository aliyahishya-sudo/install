#!/usr/bin/env bash
# Installe l'application MarchéPéi sur une Debian 13 (à lancer en root).
# Usage : ./installer_app.sh <hote_base> <mot_de_passe_base>
set -euo pipefail
DBH="${1:?hôte de la base}"; DBP="${2:?mot de passe de la base}"
apt-get update -qq
apt-get install -y -qq python3-venv python3-pip curl
id marchepei >/dev/null 2>&1 || useradd --system --home /opt/marchepei --shell /usr/sbin/nologin marchepei
mkdir -p /opt/marchepei
cp "$(dirname "$0")/../app/app.py" "$(dirname "$0")/../app/requirements.txt" /opt/marchepei/
python3 -m venv /opt/marchepei/venv
/opt/marchepei/venv/bin/pip install -q -r /opt/marchepei/requirements.txt
chown -R marchepei: /opt/marchepei
cat > /etc/marchepei.env <<ENV
DB_HOST=${DBH}
DB_USER=marchepei
DB_PASSWORD=${DBP}
DB_NAME=marchepei
ENV
chmod 640 /etc/marchepei.env; chown root:marchepei /etc/marchepei.env
cat > /etc/systemd/system/marchepei.service <<UNIT
[Unit]
Description=Application MarchéPéi
After=network-online.target

[Service]
User=marchepei
EnvironmentFile=/etc/marchepei.env
WorkingDirectory=/opt/marchepei
ExecStart=/opt/marchepei/venv/bin/gunicorn -b 0.0.0.0:8000 -w 2 app:app
Restart=on-failure

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now marchepei
sleep 2
curl -fsS http://127.0.0.1:8000/health && echo " : application démarrée"
