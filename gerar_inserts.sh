#!/usr/bin/env bash
# =============================================================================
# gerar_inserts.sh
# Lê um arquivo de estrutura e gera INSERTs SQL com valores fictícios.
#
# FORMATO DO ARQUIVO:
#   tabela|coluna|tipo   (um por linha, separador configurável)
#   Linhas começando com # são ignoradas (comentários)
#
# TIPOS SUPORTADOS:
#   INT / INTEGER / BIGINT / SMALLINT
#   VARCHAR / TEXT / CHAR / STRING
#   DECIMAL / FLOAT / DOUBLE / NUMERIC / REAL
#   BOOLEAN / BOOL
#   DATE
#   DATETIME / TIMESTAMP
#   EMAIL  (alias especial → gera e-mail fictício)
#   CPF    (alias especial → gera CPF formatado)
#   PHONE  (alias especial → gera telefone)
#   UUID   (alias especial → gera UUID v4 simples)
#
# USO:
#   chmod +x gerar_inserts.sh
#   ./gerar_inserts.sh estrutura.txt
#   ./gerar_inserts.sh estrutura.txt -n 5          # 5 linhas por tabela
#   ./gerar_inserts.sh estrutura.txt -n 10 -s ","  # separador vírgula
#   ./gerar_inserts.sh estrutura.txt -o saida.sql  # salvar em arquivo
# =============================================================================

set -euo pipefail

# ── Defaults ─────────────────────────────────────────────────────────────────
ROWS=3
SEP="|"
OUTPUT=""

# ── Dados fictícios ───────────────────────────────────────────────────────────
NOMES_PRIMEIRO=("Ana" "Bruno" "Carlos" "Daniela" "Eduardo" "Fernanda" "Gabriel"
  "Helena" "Igor" "Julia" "Lucas" "Mariana" "Nicolas" "Olivia" "Pedro"
  "Rafaela" "Samuel" "Tatiane" "Ubirajara" "Valentina")

NOMES_ULTIMO=("Silva" "Santos" "Oliveira" "Souza" "Lima" "Pereira" "Costa"
  "Ferreira" "Rodrigues" "Almeida" "Nascimento" "Carvalho" "Gomes" "Martins"
  "Araújo" "Melo" "Barbosa" "Ribeiro" "Mendes" "Castro")

DOMINIOS=("gmail.com" "hotmail.com" "yahoo.com.br" "outlook.com"
  "empresa.com.br" "ufrgs.br" "unicamp.br" "ufsc.br")

PALAVRAS=("sistema" "projeto" "produto" "servico" "item" "recurso" "modulo"
  "categoria" "registro" "entrada" "saida" "processo" "tarefa" "evento"
  "documento" "arquivo" "relatorio" "pedido" "contrato" "atividade")

ADJETIVOS=("novo" "antigo" "especial" "premium" "basico" "avancado"
  "digital" "manual" "automatico" "principal" "secundario" "teste")

CIDADES=("São Paulo" "Rio de Janeiro" "Curitiba" "Porto Alegre" "Belo Horizonte"
  "Salvador" "Recife" "Fortaleza" "Manaus" "Brasília" "Goiânia" "Florianópolis")

ESTADOS=("SP" "RJ" "PR" "RS" "MG" "BA" "PE" "CE" "AM" "DF" "GO" "SC")

# ── Utilidades ────────────────────────────────────────────────────────────────
rand()       { echo $(( RANDOM % $1 )); }
rand_range() { echo $(( $1 + RANDOM % ($2 - $1 + 1) )); }
pick()       { local arr=("$@"); echo "${arr[$(( RANDOM % ${#arr[@]} ))]}"; }

nome_primeiro() { pick "${NOMES_PRIMEIRO[@]}"; }
nome_ultimo()   { pick "${NOMES_ULTIMO[@]}"; }
nome_completo() { echo "$(nome_primeiro) $(nome_ultimo)"; }
dominio()       { pick "${DOMINIOS[@]}"; }
palavra()       { pick "${PALAVRAS[@]}"; }
adjetivo()      { pick "${ADJETIVOS[@]}"; }
cidade()        { pick "${CIDADES[@]}"; }

# Gera UUID v4 simples (sem /dev/urandom obrigatório)
uuid() {
  printf '%04x%04x-%04x-%04x-%04x-%04x%04x%04x' \
    $RANDOM $RANDOM $RANDOM \
    $(( (RANDOM & 0x0fff) | 0x4000 )) \
    $(( (RANDOM & 0x3fff) | 0x8000 )) \
    $RANDOM $RANDOM $RANDOM
}

# Gera CPF formatado (não validado matematicamente, apenas fictício)
cpf() {
  printf '%03d.%03d.%03d-%02d' \
    $(rand_range 100 999) \
    $(rand_range 100 999) \
    $(rand_range 100 999) \
    $(rand_range 10 99)
}

# Gera telefone brasileiro
phone() {
  local ddd=$(rand_range 11 99)
  printf '(%02d) 9%04d-%04d' $ddd $RANDOM $RANDOM
}

# Data aleatória nos últimos 3 anos
rand_date() {
  local year=$(rand_range 2022 2025)
  local month=$(rand_range 1 12)
  local day=$(rand_range 1 28)
  printf '%04d-%02d-%02d' $year $month $day
}

# Timestamp aleatório
rand_timestamp() {
  local h=$(rand_range 0 23)
  local m=$(rand_range 0 59)
  local s=$(rand_range 0 59)
  printf '%s %02d:%02d:%02d' "$(rand_date)" $h $m $s
}

# ── Gerador de valor por tipo ─────────────────────────────────────────────────
gerar_valor() {
  local coluna="$1"
  local tipo="${2^^}"   # uppercase
  local idx="${3:-0}"   # índice da linha (para sequências)

  # Detectar padrão pelo nome da coluna (heurística)
  local col_lower="${coluna,,}"

  case "$col_lower" in
    *email*)      tipo="EMAIL" ;;
    *cpf*)        tipo="CPF" ;;
    *telefone*|*fone*|*phone*|*celular*) tipo="PHONE" ;;
    *uuid*)       tipo="UUID" ;;
    *nome*|*name*) [[ "$tipo" != "INT"* ]] && tipo="NOME" ;;
    *cidade*|*city*) [[ "$tipo" != "INT"* ]] && tipo="CIDADE" ;;
    *ativo*|*active*|*status*|*enabled*) tipo="BOOLEAN" ;;
    *preco*|*price*|*valor*|*value*|*salario*|*saldo*) tipo="DECIMAL" ;;
    *descricao*|*description*|*obs*|*observ*) tipo="TEXT" ;;
  esac

  case "$tipo" in
    INT|INTEGER|BIGINT|SMALLINT)
      if [[ "$col_lower" == *"id"* ]]; then
        echo $(( idx + 1 ))
      else
        rand_range 1 9999
      fi
      ;;

    DECIMAL|FLOAT|DOUBLE|NUMERIC|REAL)
      local inteiro=$(rand_range 1 9999)
      local centavos=$(rand_range 0 99)
      printf '%d.%02d' $inteiro $centavos
      ;;

    BOOLEAN|BOOL)
      local v=$(rand_range 0 1)
      [[ $v -eq 1 ]] && echo "TRUE" || echo "FALSE"
      ;;

    DATE)
      echo "'$(rand_date)'"
      ;;

    DATETIME|TIMESTAMP)
      echo "'$(rand_timestamp)'"
      ;;

    EMAIL)
      local primeiro="${NOMES_PRIMEIRO[$(( RANDOM % ${#NOMES_PRIMEIRO[@]} ))],,}"
      local ultimo="${NOMES_ULTIMO[$(( RANDOM % ${#NOMES_ULTIMO[@]} ))],,}"
      local num=$(rand_range 1 99)
      echo "'${primeiro}.${ultimo}${num}@$(dominio)'"
      ;;

    CPF)
      echo "'$(cpf)'"
      ;;

    PHONE)
      echo "'$(phone)'"
      ;;

    UUID)
      echo "'$(uuid)'"
      ;;

    NOME)
      echo "'$(nome_completo)'"
      ;;

    CIDADE)
      echo "'$(cidade)'"
      ;;

    TEXT)
      local p1="$(adjetivo)" p2="$(palavra)"
      echo "'Descrição ${p1} de ${p2} número $(rand_range 1 999)'"
      ;;

    VARCHAR|CHAR|STRING|*)
      # Tentar inferir pelo nome da coluna
      case "$col_lower" in
        *nome*|*name*)
          echo "'$(nome_completo)'"
          ;;
        *titulo*|*title*|*assunto*|*subject*)
          echo "'$(adjetivo) $(palavra) $(rand_range 1 100)'"
          ;;
        *descricao*|*description*|*obs*)
          echo "'Observação sobre $(palavra) $(rand_range 1 50)'"
          ;;
        *status*|*estado*|*state*)
          pick "'ATIVO'" "'INATIVO'" "'PENDENTE'" "'APROVADO'" "'CANCELADO'"
          ;;
        *tipo*|*type*|*categoria*|*category*)
          pick "'A'" "'B'" "'C'" "'BASICO'" "'PREMIUM'"
          ;;
        *codigo*|*code*|*cod*)
          printf "'COD%04d'" $(rand_range 1 9999)
          ;;
        *cidade*|*city*)
          echo "'$(cidade)'"
          ;;
        *estado*|*uf*)
          pick "${ESTADOS[@]/#/\'}" | sed "s/$/'/"
          local uf="${ESTADOS[$(( RANDOM % ${#ESTADOS[@]} ))]}"
          echo "'$uf'"
          ;;
        *)
          echo "'$(palavra)_$(rand_range 1 999)'"
          ;;
      esac
      ;;
  esac
}

# ── Parser principal ──────────────────────────────────────────────────────────
gerar_inserts() {
  local arquivo="$1"

  # Acumular colunas e tipos por tabela (preservando ordem)
  declare -A tab_cols   # tabela → "col1 col2 ..."
  declare -A tab_types  # tabela|col → tipo
  declare -a tab_order  # ordem de aparição das tabelas

  while IFS= read -r linha || [[ -n "$linha" ]]; do
    # Ignorar linhas vazias e comentários
    [[ -z "${linha// }" ]] && continue
    [[ "$linha" =~ ^[[:space:]]*# ]] && continue

    # Dividir pelo separador
    IFS="$SEP" read -r tabela coluna tipo <<< "$linha"

    # Limpar espaços
    tabela="${tabela// /}"; tabela="${tabela//	/}"
    coluna="${coluna// /}"; coluna="${coluna//	/}"
    tipo="${tipo// /}";   tipo="${tipo//	/}"

    [[ -z "$tabela" || -z "$coluna" || -z "$tipo" ]] && continue

    # Registrar ordem da tabela
    if [[ -z "${tab_cols[$tabela]+x}" ]]; then
      tab_order+=("$tabela")
      tab_cols[$tabela]=""
    fi
    tab_cols[$tabela]+="$coluna "
    tab_types["${tabela}|${coluna}"]="$tipo"

  done < "$arquivo"

  # Gerar INSERTs para cada tabela
  local output=""
  for tabela in "${tab_order[@]}"; do
    local cols="${tab_cols[$tabela]}"
    # Transformar string de colunas em array
    read -ra col_arr <<< "$cols"

    output+="-- ============================================================\n"
    output+="-- Tabela: $tabela (${#col_arr[@]} colunas, $ROWS registros)\n"
    output+="-- ============================================================\n"

    for (( i=0; i<ROWS; i++ )); do
      local lista_cols=""
      local lista_vals=""

      for coluna in "${col_arr[@]}"; do
        local tipo="${tab_types["${tabela}|${coluna}"]}"
        local val
        val=$(gerar_valor "$coluna" "$tipo" "$i")

        lista_cols+="${coluna}, "
        lista_vals+="${val}, "
      done

      # Remover vírgulas finais
      lista_cols="$(echo "$lista_cols" | sed 's/,[[:space:]]*$//')"
      lista_vals="$(echo "$lista_vals" | sed 's/,[[:space:]]*$//')"

      output+="INSERT INTO ${tabela} (${lista_cols})\n"
      output+="  VALUES (${lista_vals});\n"
    done
    output+="\n"
  done

  printf '%b' "$output"
}

# ── Ajuda ─────────────────────────────────────────────────────────────────────
usage() {
  cat << HELP
Uso: $0 <arquivo_estrutura> [opções]

Opções:
  -n <número>   Quantidade de INSERTs por tabela (padrão: 3)
  -s <sep>      Separador de campos no arquivo (padrão: |)
  -o <arquivo>  Salvar resultado em arquivo SQL
  -h            Exibir esta ajuda

Formato do arquivo de estrutura:
  tabela${SEP}coluna${SEP}TIPO   (uma por linha)
  # Linhas com # são comentários

Tipos suportados:
  INT, VARCHAR, TEXT, DECIMAL, BOOLEAN, DATE, TIMESTAMP
  + aliases: EMAIL, CPF, PHONE, UUID

Exemplo:
  $0 estrutura.txt -n 5 -o inserts.sql
HELP
  exit 0
}

# ── Parse de argumentos ───────────────────────────────────────────────────────
[[ $# -eq 0 ]] && usage

ARQUIVO="$1"; shift

[[ ! -f "$ARQUIVO" ]] && { echo "❌ Arquivo não encontrado: $ARQUIVO"; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    -n) ROWS="$2";  shift 2 ;;
    -s) SEP="$2";   shift 2 ;;
    -o) OUTPUT="$2"; shift 2 ;;
    -h) usage ;;
    *)  echo "Opção desconhecida: $1"; usage ;;
  esac
done

# ── Executar ──────────────────────────────────────────────────────────────────
echo "-- Gerado por gerar_inserts.sh em $(date '+%Y-%m-%d %H:%M:%S')"
echo "-- Arquivo: $ARQUIVO | Linhas por tabela: $ROWS"
echo ""

RESULTADO=$(gerar_inserts "$ARQUIVO")

if [[ -n "$OUTPUT" ]]; then
  { echo "-- Gerado por gerar_inserts.sh em $(date '+%Y-%m-%d %H:%M:%S')";
    echo "-- Arquivo: $ARQUIVO | Linhas por tabela: $ROWS"; echo "";
    echo "$RESULTADO"; } > "$OUTPUT"
  echo "✅ Salvo em: $OUTPUT"
else
  echo "$RESULTADO"
fi
