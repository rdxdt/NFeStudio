#!/usr/bin/env bash
# Empacota a versão release do NFeStudio (Linux64) em um .deb gravado em dist/.
set -euo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BINARIO="$RAIZ/bin/linux64/nfestudio"
MODELO="$RAIZ/packaging/linux64/deb/nfestudio"
DESKTOP="$RAIZ/packaging/linux64/common/nfestudio.desktop"
ICONE="$RAIZ/images/icons/nfestudio.png"
MONTAGEM="$RAIZ/build/linux64/deb"
PACOTE="$MONTAGEM/nfestudio"
ACBR_DIR="${ACBR_DIR:-/opt/acbr}"
SCHEMAS="$ACBR_DIR/Exemplos/ACBrDFe/Schemas/NFe"

COMPILAR=1

uso() {
  cat <<EOT
Uso: ./package-deb.sh [opções]

  -n, --no-build   empacota o binário existente em bin/linux64, sem recompilar
  -h, --help       exibe esta ajuda

A versão do pacote é a do campo Version em packaging/linux64/deb/nfestudio/DEBIAN/control.

Variável ACBR_DIR: pasta do ACBr, de onde são copiados os schemas XSD da NF-e (padrão: /opt/acbr).
EOT
}

erro() {
  echo "erro: $*" >&2
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -n|--no-build) COMPILAR=0; shift ;;
    -h|--help) uso; exit 0 ;;
    *) uso >&2; erro "opção inválida: $1" ;;
  esac
done

command -v dpkg-deb >/dev/null 2>&1 || erro "dpkg-deb não encontrado; instale o pacote dpkg"
command -v dpkg-shlibdeps >/dev/null 2>&1 || erro "dpkg-shlibdeps não encontrado; instale o pacote dpkg-dev"
compgen -G "$SCHEMAS/*.xsd" >/dev/null || erro "schemas da NF-e não encontrados em $SCHEMAS; defina ACBR_DIR"

[[ $COMPILAR -eq 1 ]] && "$RAIZ/build.sh" --mode release --platform linux
[[ -x "$BINARIO" ]] || erro "binário não encontrado: $BINARIO (execute sem --no-build)"

echo "==> montando o pacote"
# a montagem é feita fora de packaging/ para não levar os .gitkeep nem sujar a árvore versionada
rm -rf "$MONTAGEM"
install -d -m755 "$PACOTE/DEBIAN"
(cd "$MODELO" && find usr -type d -exec install -d -m755 "$PACOTE/{}" \;)
(cd "$MODELO" && find usr -type f ! -name .gitkeep -exec install -m644 "{}" "$PACOTE/{}" \;)
install -m755 "$BINARIO" "$PACOTE/usr/bin/nfestudio"
install -m644 "$DESKTOP" "$PACOTE/usr/share/applications/"
install -m644 "$ICONE" "$PACOTE/usr/share/icons/hicolor/256x256/apps/nfestudio.png"
install -m644 "$SCHEMAS"/*.xsd "$PACOTE/usr/share/nfestudio/Schemas/"

# dependências das bibliotecas ligadas ao binário; as abertas em runtime (dlopen) não aparecem aqui e
# ficam fixas no control. O dpkg-shlibdeps exige um debian/control na pasta atual
mkdir -p "$MONTAGEM/shlibdeps/debian"
printf 'Source: nfestudio\n\nPackage: nfestudio\nArchitecture: amd64\n' >"$MONTAGEM/shlibdeps/debian/control"
Dependencias="$(cd "$MONTAGEM/shlibdeps" && dpkg-shlibdeps -O "$PACOTE/usr/bin/nfestudio" | sed -n 's/^shlibs:Depends=//p')"
[[ -n "$Dependencias" ]] || erro "dpkg-shlibdeps não retornou dependências"

Tamanho="$(du -sk --apparent-size "$PACOTE/usr" | cut -f1)"
Somas="$(cd "$PACOTE" && find usr -type f -print0 | sort -z | xargs -0 md5sum)"
sed -e "s/\${shlibs:Depends}/$Dependencias/" -e "/^Architecture:/a Installed-Size: $Tamanho" \
  "$MODELO/DEBIAN/control" >"$PACOTE/DEBIAN/control"
echo "$Somas" >"$PACOTE/DEBIAN/md5sums"
chmod 644 "$PACOTE/DEBIAN/control" "$PACOTE/DEBIAN/md5sums"

mkdir -p "$RAIZ/dist"
dpkg-deb --build --root-owner-group "$PACOTE" "$RAIZ/dist"
