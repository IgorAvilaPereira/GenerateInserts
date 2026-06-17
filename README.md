# GenerateInserts

Script bash que lê um arquivo de estrutura de banco de dados (tabela, coluna e tipo) e gera automaticamente instruções `INSERT INTO` com valores fictícios e realistas — sem internet, sem dependências externas.

---

## Requisitos

- Bash 4.0 ou superior
- Sistemas compatíveis: Linux, macOS, WSL (Windows Subsystem for Linux)

Verifique sua versão do bash:

```bash
bash --version
```

---

## Instalação e permissões

Baixe ou copie o arquivo `gerar_inserts.sh` e conceda permissão de execução:

```bash
# Dar permissão de execução ao script
chmod +x gerar_inserts.sh

# Verificar se a permissão foi aplicada (deve aparecer um 'x' nas flags)
ls -lh gerar_inserts.sh
# -rwxr-xr-x  1 usuario grupo  6,2K jun 17 20:00 gerar_inserts.sh
```

Se quiser que o script seja acessível de qualquer diretório no terminal, mova-o para um diretório do seu `PATH`:

```bash
# Opção 1: pasta local do usuário (recomendado)
mkdir -p ~/.local/bin
cp gerar_inserts.sh ~/.local/bin/gerar_inserts
chmod +x ~/.local/bin/gerar_inserts

# Opção 2: disponível para todos os usuários do sistema (requer sudo)
sudo cp gerar_inserts.sh /usr/local/bin/gerar_inserts
sudo chmod +x /usr/local/bin/gerar_inserts

# Confirmar que o PATH inclui ~/.local/bin (se usou opção 1)
echo $PATH

# Se não incluir, adicione ao final do seu ~/.bashrc ou ~/.zshrc:
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

Após isso, você poderá chamar `gerar_inserts` de qualquer lugar.

---

## Formato do arquivo de estrutura

Cada linha representa uma coluna de uma tabela, no formato:

```
tabela|coluna|TIPO
```

O separador padrão é `|`, mas pode ser trocado com a opção `-s`.

Linhas que começam com `#` são tratadas como comentários e ignoradas. Linhas em branco também são ignoradas.

Exemplo de arquivo `estrutura.txt`:

```
# Tabela de usuários
usuarios|id|INT
usuarios|nome|VARCHAR
usuarios|email|VARCHAR
usuarios|cpf|CPF
usuarios|telefone|PHONE
usuarios|idade|INT
usuarios|ativo|BOOLEAN
usuarios|saldo|DECIMAL
usuarios|criado_em|DATE

# Tabela de produtos
produtos|id|INT
produtos|codigo|VARCHAR
produtos|nome|VARCHAR
produtos|descricao|TEXT
produtos|preco|DECIMAL
produtos|estoque|INT
produtos|status|VARCHAR
produtos|criado_em|TIMESTAMP

# Tabela de pedidos
pedidos|id|INT
pedidos|uuid|UUID
pedidos|usuario_id|INT
pedidos|produto_id|INT
pedidos|valor_total|DECIMAL
pedidos|status|VARCHAR
pedidos|criado_em|TIMESTAMP
```

---

## Uso

```
./gerar_inserts.sh <arquivo_estrutura> [opções]
```

### Opções disponíveis

| Opção | Descrição | Padrão |
|---|---|---|
| `-n <número>` | Quantidade de INSERTs por tabela | `3` |
| `-s <separador>` | Separador de campos no arquivo | `\|` |
| `-o <arquivo>` | Salvar o resultado em um arquivo `.sql` | (imprime no terminal) |
| `-h` | Exibir ajuda | — |

---

## Exemplos

### Uso básico — imprime no terminal

```bash
./gerar_inserts.sh estrutura.txt
```

Saída:

```sql
-- Gerado por gerar_inserts.sh em 2025-06-17 20:00:00
-- Arquivo: estrutura.txt | Linhas por tabela: 3

-- ============================================================
-- Tabela: usuarios (9 colunas, 3 registros)
-- ============================================================
INSERT INTO usuarios (id, nome, email, cpf, telefone, idade, ativo, saldo, criado_em)
  VALUES (1, 'Mariana Carvalho', 'lucas.santos44@gmail.com', '342.871.903-56', '(11) 97823-1045', 847, TRUE, 2773.23, '2024-03-15');
INSERT INTO usuarios (id, nome, email, cpf, telefone, idade, ativo, saldo, criado_em)
  VALUES (2, 'Igor Nascimento', 'ana.oliveira12@hotmail.com', '198.450.732-81', '(51) 94512-8830', 2341, FALSE, 582.61, '2023-09-07');
INSERT INTO usuarios (id, nome, email, cpf, telefone, idade, ativo, saldo, criado_em)
  VALUES (3, 'Daniela Melo', 'pedro.ferreira77@empresa.com.br', '674.219.085-43', '(21) 92007-6614', 119, TRUE, 200.89, '2022-11-22');
```

---

### Gerar 10 INSERTs por tabela

```bash
./gerar_inserts.sh estrutura.txt -n 10
```

---

### Salvar resultado em um arquivo SQL

```bash
./gerar_inserts.sh estrutura.txt -n 5 -o inserts.sql
```

O arquivo `inserts.sql` será criado (ou sobrescrito) com todos os INSERTs gerados.

---

### Usar separador diferente (vírgula)

Se o seu arquivo usa vírgula como separador:

```
usuarios,id,INT
usuarios,nome,VARCHAR
```

```bash
./gerar_inserts.sh estrutura.txt -s ","
```

---

### Usar separador tab

```bash
./gerar_inserts.sh estrutura.txt -s $'\t'
```

---

### Combinando todas as opções

```bash
./gerar_inserts.sh estrutura.txt -n 20 -s "|" -o dados_teste.sql
```

---

### Redirecionar saída para outro arquivo manualmente

```bash
./gerar_inserts.sh estrutura.txt -n 50 > seed.sql
```

---

### Visualizar as primeiras linhas geradas

```bash
./gerar_inserts.sh estrutura.txt -n 10 | head -30
```

---

### Executar direto no banco de dados (MySQL)

```bash
./gerar_inserts.sh estrutura.txt -n 100 -o seed.sql
mysql -u root -p meu_banco < seed.sql
```

---

### Executar direto no banco de dados (PostgreSQL)

```bash
./gerar_inserts.sh estrutura.txt -n 100 -o seed.sql
psql -U postgres -d meu_banco -f seed.sql
```

---

## Tipos suportados

### Tipos SQL padrão

| Tipo no arquivo | O que gera |
|---|---|
| `INT`, `INTEGER`, `BIGINT`, `SMALLINT` | Número inteiro aleatório (colunas `id` geram sequencial) |
| `VARCHAR`, `CHAR`, `STRING` | Texto inferido pelo nome da coluna |
| `TEXT` | Frase descritiva aleatória |
| `DECIMAL`, `FLOAT`, `DOUBLE`, `NUMERIC`, `REAL` | Número com duas casas decimais |
| `BOOLEAN`, `BOOL` | `TRUE` ou `FALSE` |
| `DATE` | Data aleatória entre 2022 e 2025 no formato `YYYY-MM-DD` |
| `DATETIME`, `TIMESTAMP` | Data e hora aleatórias no formato `YYYY-MM-DD HH:MM:SS` |

### Aliases especiais

| Alias | O que gera | Exemplo |
|---|---|---|
| `EMAIL` | Endereço de e-mail fictício | `ana.silva32@gmail.com` |
| `CPF` | CPF formatado (fictício) | `342.871.903-56` |
| `PHONE` | Telefone celular brasileiro | `(11) 97823-1045` |
| `UUID` | UUID v4 simplificado | `a3f2b1c0-4d5e-4f6a-8b9c-...` |

---

## Heurística por nome de coluna

Além do tipo declarado, o script analisa o **nome da coluna** para gerar valores mais realistas. Você não precisa usar os aliases — basta nomear a coluna corretamente:

| Nome da coluna contém | Valor gerado |
|---|---|
| `email` | E-mail fictício |
| `cpf` | CPF formatado |
| `telefone`, `fone`, `celular`, `phone` | Telefone brasileiro |
| `uuid` | UUID v4 |
| `nome`, `name` | Nome completo de pessoa |
| `cidade`, `city` | Cidade brasileira |
| `ativo`, `active`, `enabled` | `TRUE` ou `FALSE` |
| `status`, `estado`, `state` | `ATIVO`, `INATIVO`, `PENDENTE`, etc. |
| `preco`, `price`, `valor`, `saldo`, `salario` | Decimal com centavos |
| `descricao`, `description`, `obs` | Frase descritiva |
| `codigo`, `code`, `cod` | Código no formato `COD0042` |
| `titulo`, `title`, `assunto` | Frase curta aleatória |
| `tipo`, `type`, `categoria`, `category` | `A`, `B`, `BASICO`, `PREMIUM`, etc. |
| `id` (qualquer coluna INT com "id") | Sequencial: 1, 2, 3... |

---

## Solução de problemas

**Permissão negada ao tentar executar:**

```bash
bash: ./gerar_inserts.sh: Permission denied

# Solução:
chmod +x gerar_inserts.sh
```

**Erro "bad interpreter" no macOS:**

```bash
/usr/bin/env: bash: No such file or directory

# Instale o bash via Homebrew:
brew install bash

# Ou execute diretamente com bash:
bash gerar_inserts.sh estrutura.txt
```

**Erro de sintaxe no bash antigo (macOS tem bash 3.x por padrão):**

```bash
# Verifique a versão:
bash --version

# Se for 3.x, instale a versão atual via Homebrew:
brew install bash

# Execute apontando para o bash do Homebrew:
/usr/local/bin/bash gerar_inserts.sh estrutura.txt
# ou no Apple Silicon:
/opt/homebrew/bin/bash gerar_inserts.sh estrutura.txt
```

**Arquivo não encontrado:**

```bash
❌ Arquivo não encontrado: estrutura.txt

# Verifique se o arquivo existe e o caminho está correto:
ls -lh estrutura.txt
pwd
```

**Separador errado — colunas não são reconhecidas:**

```bash
# Se o arquivo usa vírgula em vez de pipe:
./gerar_inserts.sh estrutura.txt -s ","

# Se usa tab:
./gerar_inserts.sh estrutura.txt -s $'\t'
```

---

## Estrutura do projeto

```
.
├── gerar_inserts.sh   # Script principal
├── estrutura.txt      # Seu arquivo de estrutura (você cria)
├── README.md          # Esta documentação
└── inserts.sql        # Arquivo gerado (opcional, via -o)
```

---

## Limitações conhecidas

- CPFs gerados são fictícios e não passam em validação de dígitos verificadores.
- UUIDs são simplificados (gerados com `$RANDOM`) e não seguem o padrão criptográfico do RFC 4122.
- Datas geradas ficam no intervalo 2022–2025. Para mudar, edite as variáveis `rand_date()` dentro do script.
- O script não cria as tabelas (`CREATE TABLE`) — apenas os `INSERT INTO`.
