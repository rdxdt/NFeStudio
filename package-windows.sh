#!/usr/bin/env bash
# Empacota o binário Release-Win64, as DLLs e os schemas informados em dist/nfestudio-<versão>-win64.zip.
set -euo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BINARIO="$RAIZ/bin/win64/nfestudio.exe"
CONTROL="$RAIZ/packaging/linux64/deb/nfestudio/DEBIAN/control"

DLLS=()
SCHEMAS=""

uso() {
  cat <<EOF
Uso: ./package-windows.sh -d arquivo.dll [arquivo.dll ...] [-s pasta]

  -d, --dlls ARQUIVO...  DLLs de 64 bits incluídas no zip, ao lado do executável
  -s, --schemas PASTA    pasta com os .xsd da NF-e, incluídos no zip em Schemas/ (no ACBr:
                         Exemplos/ACBrDFe/Schemas/NFe)
  -h, --help             exibe esta ajuda

O executável deve ter sido gerado antes com: ./build.sh -m release -p windows

Exemplos:
  ./package-windows.sh -d ~/dlls/libxml2.dll ~/dlls/libiconv.dll
  ./package-windows.sh -d ~/dlls/*.dll -s ~/ACBr/Exemplos/ACBrDFe/Schemas/NFe
EOF
}

erro() {
  echo "erro: $*" >&2
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -d|--dlls)
      shift
      while [[ $# -gt 0 && "$1" != -* ]]; do DLLS+=("$1"); shift; done ;;
    -s|--schemas)
      [[ -n "${2:-}" ]] || erro "informe a pasta em $1"
      SCHEMAS="$2"; shift 2 ;;
    -h|--help) uso; exit 0 ;;
    *) uso >&2; erro "opção inválida: $1" ;;
  esac
done

for Comando in zip file; do
  command -v "$Comando" >/dev/null 2>&1 || erro "comando '$Comando' não encontrado"
done
[[ ${#DLLS[@]} -gt 0 ]] || { uso >&2; erro "nenhuma DLL informada"; }
[[ -f "$BINARIO" ]] || erro "$BINARIO não encontrado; execute ./build.sh -m release -p windows"

for Dll in "${DLLS[@]}"; do
  [[ -f "$Dll" ]] || erro "DLL não encontrada: $Dll"
  [[ "${Dll,,}" == *.dll ]] || erro "o arquivo não é uma DLL: $Dll"
  # o executável é win64 e não carrega DLLs de 32 bits
  [[ "$(file -bL -- "$Dll")" == PE32+*x86-64* ]] || erro "a DLL não é de 64 bits (x86-64): $Dll"
done

if [[ -n "$SCHEMAS" ]]; then
  [[ -d "$SCHEMAS" ]] || erro "pasta de schemas não encontrada: $SCHEMAS"
  # o ACBr não procura os schemas em subpastas
  compgen -G "$SCHEMAS/*.xsd" >/dev/null || erro "nenhum .xsd diretamente na pasta de schemas: $SCHEMAS"
fi

VERSAO="$(sed -n 's/^Version: *//p' "$CONTROL")"
[[ -n "$VERSAO" ]] || erro "versão não encontrada em $CONTROL"
ZIP="$RAIZ/dist/nfestudio-$VERSAO-win64.zip"

# sem apagar, o zip atualizaria o pacote anterior, mantendo DLLs que não foram informadas agora
rm -f "$ZIP"
echo "==> empacotando $(basename "$ZIP")"
# -j: grava sem as pastas de origem, deixando as DLLs ao lado do executável
zip -j "$ZIP" "$BINARIO" "${DLLS[@]}"
if [[ -n "$SCHEMAS" ]]; then
  # o zip não renomeia a pasta de origem; os arquivos são copiados para uma temporária chamada Schemas
  TEMP="$(mktemp -d)"
  trap 'rm -rf "$TEMP"' EXIT
  mkdir "$TEMP/Schemas"
  cp "$SCHEMAS"/*.xsd "$TEMP/Schemas/"
  (cd "$TEMP" && zip -qr "$ZIP" Schemas)
  echo "  adding: Schemas/ ($(find "$TEMP/Schemas" -type f | wc -l) arquivos)"
else
  echo "aviso: pacote sem os schemas da NF-e (use --schemas)" >&2
fi
echo "    $ZIP"
