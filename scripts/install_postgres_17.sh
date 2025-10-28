#!/bin/bash
#
# Script de instalação do PostgreSQL 17 a partir do código fonte
# Para fins de aprendizado - instalação básica sem features avançadas
# Baseado em: https://www.postgresql.org/docs/17/installation.html

set -e

# ==============================
# Variáveis principais
# ==============================
PG_VERSION="17.2"
PG_USER="postgres"
PG_HOME="/usr/local/pgsql"
PGDATA="${PG_HOME}/data"
PGBIN="${PG_HOME}/bin"
DOWNLOAD_URL="https://ftp.postgresql.org/pub/source/v${PG_VERSION}/postgresql-${PG_VERSION}.tar.gz"
SRC_DIR="/tmp/postgresql-${PG_VERSION}"
TARBALL="/tmp/postgresql-${PG_VERSION}.tar.gz"

echo "======================================"
echo "PostgreSQL ${PG_VERSION} - Instalação Mínima"
echo "======================================"

# ==============================
# 1. Dependências obrigatórias
# ==============================
echo "[1/7] Instalando dependências..."
apt-get update -y
apt-get install -y \
  build-essential \
  libreadline-dev \
  zlib1g-dev \
  wget \
  libicu-dev \
  bison \
  flex \
  sudo

# ==============================
# 2. Criar usuário postgres
# ==============================
echo "[2/7] Criando usuário ${PG_USER}..."
if ! id -u ${PG_USER} >/dev/null 2>&1; then
  useradd -m -d ${PG_HOME} -s /bin/bash ${PG_USER}
fi

mkdir -p ${PG_HOME}
chown -R ${PG_USER}:${PG_USER} ${PG_HOME}

# Adicionar PATH e variáveis de ambiente para o usuário postgres
echo "export PATH=${PGBIN}:\$PATH" >> "${PG_HOME}/.bashrc"
echo "export PGDATA=${PGDATA}" >> "${PG_HOME}/.bashrc"
echo "export PGBIN=${PGBIN}" >> "${PG_HOME}/.bashrc"

# ==============================
# 3. Baixar código fonte (com verificação)
# ==============================
echo "[3/7] Verificando código fonte..."
if [ -f "${TARBALL}" ]; then
  echo "→ Fonte já existente em ${TARBALL}, pulando download."
else
  echo "→ Baixando PostgreSQL ${PG_VERSION}..."
  wget -q --show-progress -O "${TARBALL}" "${DOWNLOAD_URL}"
fi

# ==============================
# 4. Extrair e configurar
# ==============================
if [ ! -d "${SRC_DIR}" ]; then
  echo "[4/7] Extraindo código fonte..."
  tar -xzf "${TARBALL}" -C /tmp/
else
  echo "→ Diretório fonte já existe, pulando extração."
fi

cd "${SRC_DIR}"

# ==============================
# 5. Compilar e instalar
# ==============================
if [ -x "${PGBIN}/postgres" ]; then
  echo "[5/7] PostgreSQL já compilado em ${PG_HOME}, pulando compilação."
else
  echo "[5/7] Compilando e instalando..."
  ./configure \
    --prefix=${PG_HOME} \
    --without-icu
  
  make -j"$(nproc)"
  make install
fi

# ==============================
# 6. Configurar cluster
# ==============================
echo "[6/7] Configurando cluster..."
mkdir -p ${PGDATA}
chown -R ${PG_USER}:${PG_USER} ${PG_HOME}

# Adicionar PATH e variáveis para usuários comuns
for user_home in /home/vagrant /home/aluno /root; do
  if [ -d "$user_home" ]; then
    echo "export PATH=${PGBIN}:\$PATH" >> "$user_home/.bashrc"
    echo "export PGDATA=${PGDATA}" >> "$user_home/.bashrc"
    echo "export PGBIN=${PGBIN}" >> "$user_home/.bashrc"
  fi
done

# Inicializar cluster se não existir
if [ ! -f "${PGDATA}/PG_VERSION" ]; then
  su - ${PG_USER} -c "${PGBIN}/initdb -D ${PGDATA}"
else
  echo "→ Cluster já inicializado em ${PGDATA}."
fi

# Configurar escuta e autenticação
su - ${PG_USER} -c "sed -i \"s/#listen_addresses = 'localhost'/listen_addresses = '*'/\" ${PGDATA}/postgresql.conf"
su - ${PG_USER} -c "grep -q '0.0.0.0/0' ${PGDATA}/pg_hba.conf || echo 'host all all 0.0.0.0/0 trust' >> ${PGDATA}/pg_hba.conf"

# ==============================
# 7. Iniciar PostgreSQL
# ==============================
echo "[7/7] Iniciando PostgreSQL..."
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
echo "  pg_ctl -D ${PGDATA} status  # Ver status"
echo "  pg_ctl -D ${PGDATA} stop    # Parar"
echo "  pg_ctl -D ${PGDATA} start   # Iniciar"
echo ""

# ==============================
# 8. Limpeza
# ==============================
rm -rf /tmp/postgresql-${PG_VERSION}
