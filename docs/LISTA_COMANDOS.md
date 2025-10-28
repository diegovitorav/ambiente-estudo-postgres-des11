## Logar no postgesql

```bash
sudo su - postgres
psql


## 🧭 Navegação e ajuda

```sql
\l              -- Lista todos os bancos de dados
\c nome_db      -- Conecta ao banco de dados "nome_db"
\dt             -- Lista todas as tabelas do banco atual
\d nome_tabela  -- Mostra estrutura da tabela "nome_tabela"
\du             -- Lista os usuários (roles)
\q              -- Sai do psql
```

---

## 🛠️ Administração básica - DDL

```sql
CREATE DATABASE nome_db;               -- Cria um novo banco de dados
DROP DATABASE nome_db;                 -- Remove um banco de dados
CREATE USER nome_user WITH PASSWORD 'senha';  -- Cria um novo usuário
DROP USER nome_user;                   -- Remove um usuário
GRANT ALL PRIVILEGES ON DATABASE nome_db TO nome_user;  -- Concede acesso total
```

---

## 📊 Manipulação de dados - DML

```sql
CREATE TABLE exemplo (
  id SERIAL PRIMARY KEY,
  nome TEXT,
  idade INT
);

INSERT INTO exemplo (nome, idade) VALUES ('João', 30);
SELECT * FROM exemplo;
UPDATE exemplo SET idade = 31 WHERE nome = 'João';
DELETE FROM exemplo WHERE nome = 'João';
```

---

## 🔍 Consultas úteis

```sql
SELECT version();                      -- Mostra versão do PostgreSQL
SELECT current_database();             -- Mostra banco atual
SELECT current_user;                   -- Mostra usuário atual
SELECT * FROM pg_stat_activity;        -- Mostra conexões ativas
```

---

## ⚙️ Configurações e manutenção

```sql
SHOW all;                              -- Lista todas as configurações
SHOW data_directory;                   -- Mostra onde estão os dados
SELECT pg_reload_conf();               -- Recarrega configurações
VACUUM;                                -- Limpa e otimiza o banco
ANALYZE;                               -- Atualiza estatísticas de uso
```

---

## 📁 Backup e restauração (fora do `psql`)

Esses comandos são executados no terminal do sistema, não dentro do `psql`:

```bash
pg_dump nome_db > backup.sql           # Backup do banco
psql nome_db < backup.sql              # Restaura o banco
```

---

Se quiser, posso montar um guia interativo ou script para automatizar tarefas comuns. Quer deixar isso mais prático?