#!/bin/bash
set -e

SERVICE_NAME="postgresql-17.service"
SERVICE_PATH="/etc/systemd/system/${SERVICE_NAME}"
PGDATA="/db/data"
PGBIN="/usr/local/pgsql/bin"
PGLOG="/home/postgres/logfile"

echo "🔧 Instalando serviço ${SERVICE_NAME}..."

# Cria o arquivo temporário na pasta atual
cat <<EOF > "/tmp/${SERVICE_NAME}"
[Unit]
Description=PostgreSQL 17 database server
After=network.target

[Service]
Type=forking
User=postgres
Group=postgres
Environment=PGDATA=${PGDATA}
Environment=PGBIN=${PGBIN}
ExecStart=${PGBIN}/pg_ctl start -D ${PGDATA} -l ${PGLOG}
ExecStop=${PGBIN}/pg_ctl stop -D ${PGDATA}
ExecReload=${PGBIN}/pg_ctl reload -D ${PGDATA}
PIDFile=${PGDATA}/postmaster.pid
Restart=on-failure
TimeoutSec=300

[Install]
WantedBy=multi-user.target
EOF

sudo mv "/tmp/${SERVICE_NAME}" "${SERVICE_PATH}"
sudo chmod 644 "${SERVICE_PATH}"

echo "✅ Serviço movido para ${SERVICE_PATH}"

echo "🔄 Recarregando systemd..."
sudo systemctl daemon-reload

# Verifica se o PostgreSQL está rodando fora do systemd
if sudo -u postgres "${PGBIN}/pg_ctl" status -D "${PGDATA}" | grep -q "server is running"; then
  echo "🛑 PostgreSQL está rodando fora do systemd. Parando instância manualmente..."
  sudo -u postgres "${PGBIN}/pg_ctl" stop -D "${PGDATA}" -m fast
  sleep 2
fi

echo "🚀 Habilitando e iniciando serviço..."
sudo systemctl enable "${SERVICE_NAME}"
sudo systemctl start "${SERVICE_NAME}"

sleep 5

echo "📋 Status do serviço:"
sudo systemctl status "${SERVICE_NAME}" --no-pager
