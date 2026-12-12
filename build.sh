#!/usr/bin/env bash
# Build do NFeStudio (aplicativo e testes) com lazbuild, em Linux.
# Gera binários para Linux e, por compilação cruzada, para Windows (win64).
set -euo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJETO_APP="$RAIZ/src/nfestudio.lpi"
PROJETO_TESTES="$RAIZ/tests/nfestudiotests.lpi"
LAZBUILD="${LAZBUILD:-lazbuild}"

MODO="debug"
PLATAFORMA="linux"
TESTES=0
EXECUTAR_TESTES=0
LIMPAR=0
RECOMPILAR_PACOTES=0

uso() {
  cat <<EOF
Uso: ./build.sh [opções]

  -m, --mode debug|release          modo de build (padrão: debug)
  -p, --platform linux|windows|all  plataforma de destino (padrão: linux)
  -t, --tests                       compila também o projeto de testes (sempre com informações de debug)
  -r, --run-tests                   compila e executa os testes (somente plataforma linux)
  -c, --clean                       apaga as units compiladas e os binários do destino antes da build
  -d, --rebuild-deps                recompila também os pacotes (LCL, ACBr, Zeos, Fortes Report).
                                    Necessário após atualizar os componentes ou se a build falhar com
                                    "Can't find unit" em um pacote
  -h, --help                        exibe esta ajuda

Variável LAZBUILD: caminho do lazbuild, se não estiver no PATH.

Exemplos:
  ./build.sh                               debug para Linux
  ./build.sh -m release -p all             release para Linux e Windows
  ./build.sh -m release -p windows -d      release para Windows recompilando os pacotes
  ./build.sh -r                            debug para Linux e executa os testes
EOF
}

erro() {
  echo "erro: $*" >&2
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -m|--mode) MODO="${2:-}"; shift 2 ;;
    -p|--platform) PLATAFORMA="${2:-}"; shift 2 ;;
    -t|--tests) TESTES=1; shift ;;
    -r|--run-tests) TESTES=1; EXECUTAR_TESTES=1; shift ;;
    -c|--clean) LIMPAR=1; shift ;;
    -d|--rebuild-deps) RECOMPILAR_PACOTES=1; shift ;;
    -h|--help) uso; exit 0 ;;
    *) uso >&2; erro "opção inválida: $1" ;;
  esac
done

case "$MODO" in debug|release) ;; *) erro "modo inválido: '$MODO' (use debug ou release)" ;; esac
case "$PLATAFORMA" in
  linux) PLATAFORMAS=(linux) ;;
  windows) PLATAFORMAS=(windows) ;;
  all) PLATAFORMAS=(linux windows) ;;
  *) erro "plataforma inválida: '$PLATAFORMA' (use linux, windows ou all)" ;;
esac
if [[ $EXECUTAR_TESTES -eq 1 && "$PLATAFORMA" == "windows" ]]; then
  erro "os testes do Windows não podem ser executados no Linux; use --tests para só compilá-los"
fi
command -v "$LAZBUILD" >/dev/null 2>&1 || erro "lazbuild não encontrado; instale o Lazarus ou defina LAZBUILD"

# pastas e build modes definidos em src/nfestudio.lpi
pasta_plataforma() { [[ "$1" == "linux" ]] && echo "linux64" || echo "win64"; }

build_mode() {
  local Modo Plat
  [[ "$MODO" == "debug" ]] && Modo="Debug" || Modo="Release"
  [[ "$1" == "linux" ]] && Plat="Linux64" || Plat="Win64"
  echo "$Modo-$Plat"
}

binario_app() {
  local Pasta Ext=""
  Pasta="$(pasta_plataforma "$1")"
  [[ "$1" == "windows" ]] && Ext=".exe"
  if [[ "$MODO" == "debug" ]]; then
    echo "$RAIZ/bin/$Pasta/debug/nfestudio$Ext"
  else
    echo "$RAIZ/bin/$Pasta/nfestudio$Ext"
  fi
}

binario_testes() {
  local Pasta Ext=""
  Pasta="$(pasta_plataforma "$1")"
  [[ "$1" == "windows" ]] && Ext=".exe"
  echo "$RAIZ/bin/$Pasta/tests/nfestudiotests$Ext"
}

# apaga o conteúdo da pasta, preservando-a (e o .gitkeep das pastas versionadas)
esvaziar() {
  [[ -d "$1" ]] && find "$1" -mindepth 1 ! -name .gitkeep -delete
  return 0
}

# executa o lazbuild gravando a saída completa em um log; no console ficam só erros e o resultado
executar_lazbuild() {
  local Descricao="$1" Log="$2"
  shift 2
  local Args=(-B)
  [[ $RECOMPILAR_PACOTES -eq 1 ]] && Args+=(-r)
  echo "==> $Descricao"
  mkdir -p "$(dirname "$Log")"
  if ! "$LAZBUILD" "${Args[@]}" "$@" >"$Log" 2>&1; then
    grep -E "\) (Error|Fatal):|^Error:|^Fatal:" "$Log" | head -20 >&2 || true
    echo "falha: $Descricao (log completo: $Log)" >&2
    if grep -q "Can't find unit" "$Log"; then
      echo "dica: pacotes compilados desatualizados; tente novamente com --rebuild-deps" >&2
    fi
    exit 1
  fi
}

compilar_app() {
  local Plat="$1" Pasta
  Pasta="$(pasta_plataforma "$Plat")"
  if [[ $LIMPAR -eq 1 ]]; then
    esvaziar "$RAIZ/build/$Pasta/$MODO"
    rm -f "$(binario_app "$Plat")"
  fi
  mkdir -p "$RAIZ/build/$Pasta/$MODO" "$(dirname "$(binario_app "$Plat")")"
  executar_lazbuild "aplicativo $(build_mode "$Plat")" "$RAIZ/build/$Pasta/lazbuild-app-$MODO.log" \
    --build-mode="$(build_mode "$Plat")" "$PROJETO_APP"
  echo "    $(binario_app "$Plat")"
}

compilar_testes() {
  local Plat="$1" Pasta
  Pasta="$(pasta_plataforma "$Plat")"
  if [[ $LIMPAR -eq 1 ]]; then
    esvaziar "$RAIZ/build/$Pasta/tests"
    esvaziar "$RAIZ/bin/$Pasta/tests"
  fi
  mkdir -p "$RAIZ/build/$Pasta/tests" "$RAIZ/bin/$Pasta/tests"
  if [[ "$Plat" == "linux" ]]; then
    executar_lazbuild "testes Linux64" "$RAIZ/build/$Pasta/lazbuild-tests.log" "$PROJETO_TESTES"
  else
    # o projeto de testes tem um único build mode (Linux); destino e pastas são trocados por parâmetro,
    # com caminhos relativos à pasta do projeto
    executar_lazbuild "testes Win64" "$RAIZ/build/$Pasta/lazbuild-tests.log" \
      --os=win64 --cpu=x86_64 --ws=win32 \
      --opt=-FU../build/win64/tests --opt=-o../bin/win64/tests/nfestudiotests.exe "$PROJETO_TESTES"
  fi
  echo "    $(binario_testes "$Plat")"
}

for Plat in "${PLATAFORMAS[@]}"; do
  compilar_app "$Plat"
  [[ $TESTES -eq 1 ]] && compilar_testes "$Plat"
done

if [[ $EXECUTAR_TESTES -eq 1 ]]; then
  echo "==> executando os testes"
  # o executor não inicializa um display; os forms dos testes usam a plataforma offscreen do Qt
  QT_QPA_PLATFORM=offscreen "$(binario_testes linux)" --all --format=plain
fi

echo "build concluída"
