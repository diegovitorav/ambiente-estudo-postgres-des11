# Projeto Vagrant: PostgreSQL 17 (Compilado) - DES11

Este projeto utiliza Vagrant e VirtualBox para provisionar uma máquina virtual Debian 13. O objetivo é criar um ambiente de testes limpo para **instalar manualmente o PostgreSQL 17** (v17.2) a partir do código-fonte, simulando as práticas do curso **DES11 – Administração de Banco de Dados PostgreSQL**.

## 🎯 Objetivos

  * **Automatizar** a criação de uma VM Debian 13 (`vm01`) com rede privada.
  * **Provisionar** um usuário administrador (`aluno`) com acesso `sudo` e chaves SSH.
  * **Permitir** a instalação manual do PostgreSQL 17 a partir dos scripts no diretório `shared`.
  * **Testar** o acesso local e remoto ao banco de dados.

## 📋 Pré-requisitos

Para executar este projeto, você precisará ter instalado em sua máquina **host** (seu computador):

  * [Vagrant](https://www.vagrantup.com/downloads)
  * [VirtualBox](https://www.virtualbox.org/wiki/Downloads)

## 📂 Estrutura do Projeto

```
.
├── config.yml                      # Configurações da VM (IP, Memória, CPUs)
├── README.md                       # Esta documentação
├── scripts/
│   ├── add_user.sh                 # Cria usuário 'aluno' e chaves SSH
│   └── enable_network.sh
├── shared/
│   ├── .ssh/                       # (Será criado pelo add_user.sh)
│   ├── install_postgres_17_DES11.sh  # Script principal de instalação do PostgreSQL
│   └── install_postgres_service.sh # Script (opcional) para criar o serviço systemd
└── Vagrantfile                     # Arquivo principal do Vagrant que define a VM
```

## 🚀 Como Executar

O processo é dividido em duas etapas: provisionamento da VM (automático) e instalação do PostgreSQL (manual).

### Passo 1: Provisionar a VM

No diretório raiz do projeto, execute o comando:

```bash
vagrant up
```

Este comando fará o seguinte:

1.  Baixará a imagem `bento/debian-13` (se ainda não a tiver).
2.  Criará a VM `vm01` com IP `192.168.56.10`, 2 CPUs e 2GB de RAM.
3.  Instalará dependências básicas (como `vim`, `curl`, etc.).
4.  Executará o script `scripts/add_user.sh`, que:
      * Cria o usuário `aluno` (senha: `teste`).
      * Gera um par de chaves SSH para `aluno`.
      * Copia a chave privada (`id_rsa`) para o diretório `shared/.ssh/` no seu **host**, permitindo o acesso direto.
      * Configura o usuário `aluno` com permissões `sudo` sem senha.

### Passo 2: Acessar a VM e Instalar o PostgreSQL

Após o `vagrant up` ser concluído, a VM estará no ar, mas o PostgreSQL **ainda não estará instalado**. Você deve acessá-la para executar o script de instalação.

1.  Acesse a VM usando a chave SSH gerada (do seu **host**):

    ```bash
    ssh -i shared/.ssh/id_rsa aluno@192.168.56.10 -o StrictHostKeyChecking=no
    ```

    💡 *(Como alternativa, você pode usar `vagrant ssh vm01`)*

2.  Dentro da VM, navegue até o diretório compartilhado:

    ```bash
    cd /vagrant
    ```

3.  Execute o script de instalação do PostgreSQL com `sudo`:

    ```bash
    sudo bash install_postgres_17_DES11.sh
    ```

Este script executará todo o processo de download, compilação e inicialização do cluster, conforme descrito no arquivo. Ao final, o PostgreSQL estará em execução.

## ✅ Como Testar a Instalação

Após executar o **Passo 2**, você pode testar a conexão de duas formas:

### Opção 1: Acesso Interno (Dentro da VM)

Esta é a forma padrão de administração, simulando o acesso direto ao servidor.

1.  Ainda dentro da VM (conectado como `aluno`), torne-se o usuário `postgres`:

    ```bash
    sudo su - postgres
    ```

2.  Verifique o status do serviço (usando `pg_ctl`):

    ```bash
    pg_ctl status
    # Você deve ver: pg_ctl: server is running (PID: ...)
    ```

3.  Conecte-se ao banco de dados localmente:

    ```bash
    psql
    ```

4.  Dentro do `psql`, verifique a versão e o diretório de dados:

    ```sql
    SHOW server_version;
    SHOW data_directory;
    -- Digite \q para sair
    ```

### Opção 2: Acesso Remoto (Do seu Computador Host)

O script de instalação configura o PostgreSQL para aceitar conexões remotas (`listen_addresses = '*'`) e usa o método de autenticação `trust` para a rede privada (o que dispensa senha para testes).

Você pode usar uma ferramenta gráfica (DBeaver, DataGrip, pgAdmin) ou o `psql` (se o tiver instalado no host) para se conectar.

**Configurações de Conexão:**

  * **Host:** `192.168.56.10`
  * **Porta:** `5432` (padrão)
  * **Banco de Dados:** `postgres`
  * **Usuário:** `postgres`
  * **Senha:** (deixe em branco)

> **Nota de Boas Práticas (DES11):** O método de autenticação `trust` **não é seguro** e jamais deve ser usado em produção. Ele foi usado aqui apenas para facilitar os testes no ambiente Vagrant.

## ⚙️ (Opcional) Instalando o Serviço `systemd`

A instalação padrão (`install_postgres_17_DES11.sh`) inicia o banco usando `pg_ctl` diretamente. Se preferir gerenciar o PostgreSQL como um serviço `systemd` (com `systemctl start`, `stop`, `status`), execute o segundo script manualmente.

1.  Acesse a VM (como `aluno`):

    ```bash
    ssh -i shared/.ssh/id_rsa aluno@192.168.56.10 -o StrictHostKeyChecking=no
    ```

2.  Execute o script do serviço como usuário root:

    ```bash
    sudo su
    cd /vagrant
    ./install_postgres_service.sh
    ```

Agora você pode gerenciar o serviço:

```bash
sudo systemctl status postgresql-17
sudo systemctl stop postgresql-17
sudo systemctl start postgresql-17
```

## ♻️ Ciclo de Vida do Ambiente

  * **Para desligar a VM:**
    ```bash
    vagrant halt
    ```
  * **Para ligar a VM novamente (o PostgreSQL não iniciará sozinho, a menos que o serviço systemd tenha sido configurado):**
    ```bash
    vagrant up
    ```
  * **Para destruir (apagar) a VM completamente:**
    ```bash
    vagrant destroy -f
    ```
