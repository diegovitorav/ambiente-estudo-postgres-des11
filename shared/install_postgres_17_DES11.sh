#!/bin/bash
#
# Script de instalação do PostgreSQL 17 a partir do código fonte
# Para fins de aprendizado - instalação básica sem features avançadas
# Baseado em: https://www.postgresql.org/docs/17/installation.html
# Adaptado conforme roteiro DES11-Mod02-v02_24.pdf

set -e

# ==============================
# Variáveis principais
# ==============================
PG_VERSION="17.2"
PG_USER="postgres"
PG_HOME="/home/${PG_USER}"
PG_PREFIX="/usr/local/pgsql"
PGBIN="${PG_PREFIX}/bin"
DOWNLOAD_URL="https://ftp.postgresql.org/pub/source/v${PG_VERSION}/postgresql-${PG_VERSION}.tar.gz"
SRC_DIR="/tmp/postgresql-${PG_VERSION}"
TARBALL="/tmp/postgresql-${PG_VERSION}.tar.gz"
PGDATA="/db/data"

echo "======================================"
echo "PostgreSQL ${PG_VERSION} - Instalação Mínima"
echo "======================================"

# ==============================
# 1. Dependências obrigatórias
# ==============================
echo "[1/7] Instalando dependências..."
apt-get update -y > /dev/null
apt-get install -y \
  build-essential \
  libreadline-dev \
  zlib1g-dev \
  wget \
  libicu-dev \
  bison \
  flex \
  sudo > /dev/null

# ==============================
# 2. Criar usuário e diretórios
# ==============================
echo "[2/7] Criando usuário ${PG_USER} e diretórios..."
if ! id -u ${PG_USER} >/dev/null 2>&1; then
  useradd -m -d ${PG_HOME} --user-group -s /bin/bash ${PG_USER}
fi

# Garante que o diretório home do postgres existe
mkdir -p ${PG_HOME}
chown -R ${PG_USER}:${PG_USER} ${PG_HOME}

# Cria diretório base de instalação (prefixo) e binários
mkdir -p ${PGBIN}
chown -R ${PG_USER}:${PG_USER} ${PG_PREFIX}

# Cria diretório de dados
echo "→ Criando diretório de dados em /db..."
mkdir -p /db
chown -R ${PG_USER}:${PG_USER} /db

# Adiciona variáveis de ambiente ao .bashrc do usuário postgres
{
  echo "export PATH=${PGBIN}:\$PATH"
  echo "export PGDATA=${PGDATA}"
  echo "export PGBIN=${PGBIN}"
} >> "${PG_HOME}/.bashrc"

# ==============================
# 3. Baixar código fonte
# ==============================
echo "[3/7] Verificando código fonte..."
if [ -f "${TARBALL}" ]; then
  echo "→ Fonte já existente em ${TARBALL}, pulando download."
else
  echo "→ Baixando PostgreSQL ${PG_VERSION}..."
  wget -q --show-progress -O "${TARBALL}" "${DOWNLOAD_URL}"
fi

# ==============================
# 4. Extrair código fonte
# ==============================
if [ ! -d "${SRC_DIR}" ]; then
  echo "[4/7] Extraindo código fonte..."
  tar -xzf "${TARBALL}" -C /tmp/
else
  echo "[4/7] Diretório fonte já existe, pulando extração."
fi

cd "${SRC_DIR}"

# ==============================
# 5. Compilar e instalar
# ==============================
if [ -x "${PGBIN}/postgres" ]; then
  echo "[5/7] PostgreSQL já compilado em ${PGBIN}, pulando compilação."
else
  echo "[5/7] Compilando e instalando..."
  ./configure --prefix=${PG_PREFIX} --without-icu > /dev/null
  make -j"$(nproc)" > /dev/null
  make install > /dev/null
  chown -R ${PG_USER}:${PG_USER} ${PG_PREFIX}
fi

# ==============================
# 6. Configurar cluster
# ==============================
echo "[6/7] Configurando cluster..."
mkdir -p ${PGDATA}
chown -R ${PG_USER}:${PG_USER} ${PGDATA}

# Adiciona variáveis para usuários comuns
for user_home in /home/vagrant /root; do
  if [ -d "$user_home" ]; then
    {
      echo ""
      echo "# PostgreSQL Envs"
      echo "export PATH=${PGBIN}:\$PATH"
      echo "export PGDATA=${PGDATA}"
    } >> "$user_home/.bashrc"
  fi
done

# Inicializa cluster se necessário
if [ ! -f "${PGDATA}/PG_VERSION" ]; then
  echo "→ Inicializando cluster com checksums de dados..."
  su - ${PG_USER} -c "${PGBIN}/initdb --data-checksums -D ${PGDATA}"
else
  echo "→ Cluster já inicializado em ${PGDATA}."
fi

# Configura escuta e autenticação remota
su - ${PG_USER} -c "echo \"listen_addresses = '*'\" >> ${PGDATA}/postgresql.conf"
su - ${PG_USER} -c "echo \"host all all 0.0.0.0/0 trust\" >> ${PGDATA}/pg_hba.conf"

# ==============================
# 7. Iniciar PostgreSQL
# ==============================
echo "[7/7] Iniciando PostgreSQL..."
su - ${PG_USER} -c "${PGBIN}/pg_ctl -D ${PGDATA} -m fast stop" || true
sleep 1
su - ${PG_USER} -c "${PGBIN}/pg_ctl -D ${PGDATA} -l ${PG_HOME}/logfile start"
sleep 3

echo ""
echo "✓ PostgreSQL ${PG_VERSION} instalado com sucesso!"
echo ""
echo "Para usar:"
echo "  sudo su - postgres"
echo "  psql"
echo ""
echo "Arquivos:"
echo "  Binários: ${PGBIN}/"
echo "  Dados:    ${PGDATA}"
echo ""
echo "Comandos úteis:"
echo "  pg_ctl status"
echo "  pg_ctl stop"
echo "  pg_ctl start"
echo ""

# ==============================
# 4. Limpeza (opcional)
# ==============================
echo "[8/8] Limpeza..."
read -p "Deseja remover código fonte para economizar espaço? (s/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Ss]$ ]]; then
  rm -rf "${SRC_DIR}"
  echo "✓ Código fonte removido."
else
  echo "→ Código fonte mantido em ${SRC_DIR}"
fi

echo ""
echo "Instalação concluída!"
