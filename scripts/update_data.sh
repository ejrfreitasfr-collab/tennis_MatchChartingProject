#!/usr/bin/env bash
set -euo pipefail

REMOTE="origin"

show_help() {
  cat <<'HELP'
Uso:
  ./scripts/update_data.sh [remote]

Exemplos:
  ./scripts/update_data.sh
  ./scripts/update_data.sh upstream

O que o script faz:
  1) Atualiza seu repositório com a branch padrão do remote (fast-forward only).
  2) Mostra quais arquivos de dados mudaram.

Se você não entende Git: rode apenas
  ./scripts/update_data.sh
HELP
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  show_help
  exit 0
fi

REMOTE="${1:-origin}"

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Erro: execute este script dentro da pasta do repositório (onde está o arquivo README.md)." >&2
  exit 1
fi

if ! git remote get-url "$REMOTE" >/dev/null 2>&1; then
  echo "Erro: o remote '$REMOTE' não existe neste repositório." >&2
  echo "Remotes disponíveis (use um destes nomes):" >&2
  git remote -v >&2
  exit 1
fi

DEFAULT_REF="$(git symbolic-ref --quiet --short "refs/remotes/${REMOTE}/HEAD" 2>/dev/null || true)"
if [[ -z "$DEFAULT_REF" ]]; then
  echo "INFO: remote HEAD não configurado. Tentando descobrir via fetch..."
  git fetch "$REMOTE" --prune
  git remote set-head "$REMOTE" --auto >/dev/null 2>&1 || true
  DEFAULT_REF="$(git symbolic-ref --quiet --short "refs/remotes/${REMOTE}/HEAD" 2>/dev/null || true)"
fi

if [[ -z "$DEFAULT_REF" ]]; then
  echo "Erro: não foi possível detectar a branch padrão de '$REMOTE'." >&2
  echo "Dica: rode manualmente: git pull --ff-only <remote> <branch>" >&2
  exit 1
fi

BRANCH="${DEFAULT_REF#${REMOTE}/}"
BEFORE_SHA="$(git rev-parse HEAD)"

echo "Atualizando branch atual com ${REMOTE}/${BRANCH}..."
git pull --ff-only "$REMOTE" "$BRANCH"

AFTER_SHA="$(git rev-parse HEAD)"
if [[ "$BEFORE_SHA" == "$AFTER_SHA" ]]; then
  echo "Nenhuma atualização encontrada."
  exit 0
fi

echo
printf 'Atualizado: %s -> %s\n' "$BEFORE_SHA" "$AFTER_SHA"
echo "\nArquivos de dados alterados:"
git diff --name-status "$BEFORE_SHA" "$AFTER_SHA" \
  | awk '$2 ~ /^(charting-.*\.csv|data_dictionary\.txt|MatchChart .*\.xlsm)$/ {print " - "$0}'

echo "\nConcluído. Seus dados locais já estão atualizados."
