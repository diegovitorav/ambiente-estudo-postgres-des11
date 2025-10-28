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
PG_INSTALL_DIR="/usr/local/pgsql"
PGBIN="${PG_INSTALL_DIR}/bin"
DOWNLOAD_URL="https://ftp.postgresql.org/pub/source/v${PG_VERSION}/postgresql-${PG_VERSION}.tar.gz"
SRC_DIR="/tmp/postgresql-${PG_VERSION}"
TARBALL="/tmp/postgresql-${PG_VERSION}.tar.gz"
PGDATA="/db/data"
REGRESSION_LOG="/tmp/pg_regression.log"

echo "======================================"
echo "PostgreSQL ${PG_VERSION} - Instalação Mínima"
echo "======================================"

# ==============================
# 1. Dependências obrigatórias
# ==============================
echo "[1/8] Instalando dependências..."
apt-get update -y > /dev/null
apt-get install -y \
  build-essential \
  libreadline-dev \
  zlib1g-dev \
  wget \
  libicu-dev \
  bison \
  flex \
  sudo \
  locales > /dev/null

# ==============================
# 2. Criar usuário e diretórios
# ==============================
echo "[2/8] Criando usuário ${PG_USER} e diretórios..."
if ! id -u ${PG_USER} >/dev/null 2>&1; then
  useradd -m -d ${PG_HOME} --user-group -s /bin/bash ${PG_USER}
fi

mkdir -p ${PG_HOME} ${PG_INSTALL_DIR} /db ${PGDATA}
chown -R ${PG_USER}:${PG_USER} ${PG_HOME} ${PG_INSTALL_DIR} /db ${PGDATA}

# Adiciona variáveis de ambiente ao .bashrc do usuário postgres
{
  echo ""
  echo "# PostgreSQL Envs"
  echo "export PATH=${PGBIN}:\$PATH"
  echo "export PGDATA=${PGDATA}"
  echo "export PGBIN=${PGBIN}"
  echo "export LANG=en_US.UTF-8"
  echo "export LC_ALL=en_US.UTF-8"
} >> "${PG_HOME}/.bashrc"

# ==============================
# 3. Baixar código fonte
# ==============================
echo "[3/8] Verificando código fonte..."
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
  echo "[4/8] Extraindo código fonte..."
  tar -xzf "${TARBALL}" -C /tmp/
else
  echo "[4/8] Diretório fonte já existe, pulando extração."
fi

cd "${SRC_DIR}"

# ==============================
# 5. Compilar e testar
# ==============================
if [ -x "${PGBIN}/postgres" ]; then
  echo "[5/8] PostgreSQL já compilado em ${PGBIN}, pulando compilação."
else
  echo "[5/8] Compilando PostgreSQL..."
  ./configure --prefix=${PG_INSTALL_DIR} --without-icu
  make -j"$(nproc)"

  echo "→ Executando testes de regressão com 'make check'..."
  
  # Limpar instalação temporária anterior se existir
  rm -rf "${SRC_DIR}/tmp_install"
  
  # Dar permissão para o usuário postgres no diretório de compilação
  chown -R ${PG_USER}:${PG_USER} "${SRC_DIR}"
  
  # Executar make check como usuário postgres (não pode rodar como root)
  if su - ${PG_USER} -c "cd ${SRC_DIR} && make check" > "${REGRESSION_LOG}" 2>&1; then
    echo "✓ Teste de regressão concluído com sucesso."
  else
    echo "⚠️ Teste de regressão falhou. Detalhes:"
    echo ""
    
    # Mostrar log do initdb-template se existir
    if [ -f "${SRC_DIR}/tmp_install/log/initdb-template.log" ]; then
      echo "=== Log do initdb-template ==="
      cat "${SRC_DIR}/tmp_install/log/initdb-template.log"
      echo ""
    fi
    
    # Mostrar últimas linhas do regression.log
    echo "=== Últimas linhas do regression.log ==="
    tail -50 "${REGRESSION_LOG}"
    echo ""
    
    echo "Logs salvos em:"
    echo "  - ${REGRESSION_LOG}"
    echo "  - ${SRC_DIR}/tmp_install/log/"
    echo ""
    
    read -p "Deseja continuar a instalação mesmo assim? (s/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Ss]$ ]]; then
      exit 1
    fi
  fi

  echo "→ Instalando binários..."
  make install
  chown -R ${PG_USER}:${PG_USER} ${PG_INSTALL_DIR}
fi

# ==============================
# 6. Configurar cluster
# ==============================
echo "[6/8] Configurando cluster..."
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

if [ ! -f "${PGDATA}/PG_VERSION" ]; then
  echo "→ Inicializando cluster com checksums de dados..."
  su - ${PG_USER} -c "LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 ${PGBIN}/initdb --data-checksums -D ${PGDATA}"
else
  echo "→ Cluster já inicializado em ${PGDATA}."
fi

su - ${PG_USER} -c "echo \"listen_addresses = '*'\" >> ${PGDATA}/postgresql.conf"
su - ${PG_USER} -c "echo \"host all all 0.0.0.0/0 trust\" >> ${PGDATA}/pg_hba.conf"

# ==============================
# 7. Iniciar PostgreSQL
# ==============================
echo "[7/8] Iniciando PostgreSQL..."
su - ${PG_USER} -c "${PGBIN}/pg_ctl -D ${PGDATA} -m fast stop" 2>/dev/null || true
sleep 1
su - ${PG_USER} -c "${PGBIN}/pg_ctl -D ${PGDATA} -l ${PG_HOME}/logfile start"
sleep 3

# Verificar se iniciou corretamente
if su - ${PG_USER} -c "${PGBIN}/pg_ctl -D ${PGDATA} status" > /dev/null 2>&1; then
  echo ""
  echo "✓ PostgreSQL ${PG_VERSION} instalado e iniciado com sucesso!"
else
  echo ""
  echo "⚠️ PostgreSQL instalado mas não está rodando. Verifique ${PG_HOME}/logfile"
fi

echo ""
echo "Para usar:"
echo "  sudo su - postgres"
echo "  psql"
echo ""
echo "Arquivos:"
echo "  Binários: ${PGBIN}/"
echo "  Dados:    ${PGDATA}"
echo "  Logs:     ${PG_HOME}/logfile"
echo ""
echo "Comandos úteis:"
echo "  pg_ctl status"
echo "  pg_ctl stop"
echo "  pg_ctl start"
echo ""

# ==============================
# 8. Limpeza (opcional)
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