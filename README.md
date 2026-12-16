# NFeStudio
Visualização, impressão de DANFe e relatórios em um aplicativo só

## Estrutura do projeto

```
NFeStudio/
├── src/                              # Código-fonte Lazarus
│   ├── nfestudio.lpi                 # Projeto Lazarus (build modes, pacotes)
│   ├── nfestudio.lpr                 # Programa principal
│   ├── nfestudio.ico                 # Ícone da aplicação
│   ├── nfestudio.res                 # Recursos compilados (ícone, manifest)
│   ├── ufrmmain.pas/.lfm             # Formulário principal (frmMain): conexão, ACBrNFe, DANFE e impressora
│   ├── udmdnfe.pas/.lfm              # Data module da NF-e (dmdNFe): queries de persistência no SQLite
│   ├── uprocessadornfe.pas           # Importação de arquivos XML de NF-e para o banco (TProcessadorNFe)
│   ├── uemissaonfe.pas               # Regras de emissão de NF-e/NFC-e, sem interface (TEmissaoNFe)
│   ├── ufrmemissaonfe.pas/.lfm       # Formulário de emissão de NF-e/NFC-e (frmEmissaoNFe)
│   ├── ufrmnfedetalhes.pas/.lfm      # Exibição somente leitura dos dados da NF-e selecionada (frmNFeDetalhes)
│   ├── ufrmimprimirdanfe.pas/.lfm    # Escolha do modelo de impressão da DANFE (frmImprimirDANFE)
│   ├── ufrmconfig.pas/.lfm           # Edição do arquivo INI de configuração (frmConfig)
│   ├── ufrmrelatorios.pas/.lfm       # Opções de relatório (frmRelatorios)
│   ├── ureltotalsintetico.pas/.lfm   # Relatório Fortes Report de totais por dia (relTotaisSintetico)
│   ├── usaenfce.pas                  # Listagem e download de XML de NFC-e pelo SAE NFC-e da SEFAZ-SP (TSAENFCe)
│   ├── ufrmsaenfce.pas/.lfm          # Formulário de listagem e download do SAE NFC-e (frmSAENFCe)
│   ├── ufrmaguarde.pas/.lfm          # Diálogo de espera com barra de progresso (frmAguarde)
│   └── ulog.pas                      # Log do aplicativo em arquivo texto
├── tests/                            # Projeto de testes (FPCUnit)
│   ├── nfestudiotests.lpi            # Projeto Lazarus dos testes
│   ├── nfestudiotests.lpr            # Executor dos testes (console)
│   ├── tst<unit>.pas                 # Conjunto de testes de cada unit de src/
│   └── fixtures/                     # Arquivos de apoio aos testes
│       ├── 3515...111298-nfe.xml     # XML de NF-e autorizada usado na importação e na emissão
│       └── certificado-teste-legado.pfx  # Certificado de teste em formato PFX legado (OpenSSL)
├── images/                           # Imagens do projeto
│   ├── icons/                        # nfestudio.png (ícone usado nos pacotes)
│   ├── logos/
│   └── screenshots/
├── docs/                             # Documentação
│   ├── manual/                       # Manual do usuário
│   └── dev/                          # Documentação técnica: um <unit>.md para cada unit de src/
├── build/                            # Units compiladas (.ppu/.o) e logs do lazbuild por plataforma
│   ├── win64/
│   └── linux64/
├── bin/                              # Executáveis finais por plataforma
│   ├── win64/
│   └── linux64/
├── packaging/
│   └── linux64/
│       ├── common/                   # Arquivos comuns aos pacotes (nfestudio.desktop)
│       ├── deb/
│       │   └── nfestudio/            # Modelo do pacote .deb (DEBIAN/control, usr/share/doc/.../copyright)
│       └── rpm/                      # _topdir do rpmbuild
│           ├── SPECS/                # nfestudio.spec
│           └── SOURCES/              # Binário, .desktop e ícone copiados antes do build
├── dist/                             # Pacotes gerados (.deb, .rpm, .zip win64)
├── build.sh                          # Build no Linux (Linux e, por compilação cruzada, Windows)
├── build.cmd / build.ps1             # Build no Windows
├── package-deb.sh                    # Gera o pacote .deb em dist/
├── package-windows.sh                # Gera o .zip win64 (binário, DLLs e schemas) em dist/
├── .gitattributes                    # Finais de linha fixos dos scripts (.sh LF, .ps1/.cmd CRLF)
├── AGENTS.md / CLAUDE.md             # Guia do projeto (convenções e regras de código)
└── LICENSE                           # Licença
```

O projeto (`src/nfestudio.lpi`) possui os seguintes *Build Modes*:

| Modo            | Target OS / CPU  | Widgetset | Unit output (`-FU`)         | Executável (`-o`)                    |
|-----------------|------------------|-----------|-----------------------------|--------------------------------------|
| Debug-Linux64   | linux / x86_64   | qt6       | `../build/linux64/debug`    | `../bin/linux64/debug/nfestudio`     |
| Release-Linux64 | linux / x86_64   | qt6       | `../build/linux64/release`  | `../bin/linux64/nfestudio`           |
| Debug-Win64     | win64 / x86_64   | win32     | `../build/win64/debug`      | `../bin/win64/debug/nfestudio.exe`   |
| Release-Win64   | win64 / x86_64   | win32     | `../build/win64/release`    | `../bin/win64/nfestudio.exe`         |

- **Debug**: sem otimização, informação de debug DWARF3 (`-gw3 -gl`), heaptrc (`-gh`),
  checagens de range/overflow/IO/stack (`-CirotR`), assertions e `-dDEBUG`.
- **Release**: otimização `-O3`, smart linking (`-CX -XX`), sem informação de debug e
  com símbolos removidos (`-Xs`), além de `-dRELEASE`.

As builds Linux64 usam o widgetset **Qt6**, que depende da biblioteca de bindings
Qt6Pas. Para compilar é necessário o pacote de desenvolvimento e, para executar, apenas
a biblioteca:

```sh
# Debian/Ubuntu
sudo apt install libqt6pas-dev   # compilação
sudo apt install libqt6pas6      # execução

# Fedora
sudo dnf install qt6pas-devel    # compilação
sudo dnf install qt6pas          # execução
```

Compilação pela linha de comando:

```sh
lazbuild --bm=Release-Linux64 src/nfestudio.lpi
lazbuild --bm=Release-Win64   src/nfestudio.lpi   # cross-compile (requer FPC x86_64-win64)
```

### Scripts de build

Os scripts na raiz compilam o aplicativo e, opcionalmente, os testes, sempre com `-B` (recompila as units
do projeto, inclusive após mudanças só nos `.lfm`). A saída completa do `lazbuild` fica em
`build/<plataforma>/lazbuild-*.log`; no console aparecem só os erros e os executáveis gerados.

**Linux** (`build.sh`): gera Linux e, por compilação cruzada, Windows.

```sh
./build.sh                          # Debug-Linux64
./build.sh -m release -p all        # Release-Linux64 e Release-Win64
./build.sh -m release -p windows    # Release-Win64
./build.sh -t -p all                # inclui o projeto de testes (bin/<plataforma>/tests)
./build.sh -r                       # Debug-Linux64, compila e executa os testes
./build.sh -c -m release            # apaga units e binário do destino antes
./build.sh -d -p windows            # recompila também os pacotes (LCL, ACBr, Zeos, Fortes)
./build.sh -h                       # ajuda
```

**Windows** (`build.cmd`, atalho para `build.ps1` que dispensa ajustar a política de execução do
PowerShell): gera somente Windows.

```bat
build.cmd                           :: Debug-Win64
build.cmd -Mode release             :: Release-Win64
build.cmd -Tests                    :: inclui o projeto de testes
build.cmd -RunTests                 :: compila e executa os testes
build.cmd -Clean -Mode release      :: apaga units e binário do destino antes
build.cmd -RebuildDeps              :: recompila também os pacotes
```

Se o `lazbuild` não estiver no `PATH` (ou, no Windows, em `C:\lazarus`), informe o caminho na variável
`LAZBUILD`.

Use a opção de recompilar os pacotes (`-d`/`-RebuildDeps`) depois de atualizar o ACBr, o Zeos ou o Fortes
Report, ou quando a build falhar com `Can't find unit` dentro de um pacote: units já compiladas de uma
versão anterior do componente ficam na pasta de saída do pacote e não são recompiladas sozinhas (comum na
primeira build cruzada para Windows depois de uma atualização).

O projeto de testes tem um único build mode (Linux64). Para Windows os scripts trocam destino e pastas por
parâmetro do `lazbuild` (`--os`, `--ws`, `-FU`, `-o`).

Os pacotes abaixo devem ser gerados a partir do modo **Release-Linux64**.

### Empacotamento (linux64)

**.deb** (`package-deb.sh`, requer `dpkg-dev`): compila o Release-Linux64, monta o pacote em
`build/linux64/deb` a partir do modelo em `packaging/linux64/deb/nfestudio` e grava o `.deb` em `dist/`.

```sh
./package-deb.sh        # compila e empacota
./package-deb.sh -n     # empacota o binário existente, sem recompilar
sudo apt install ./dist/nfestudio_0.1.0_amd64.deb
```

A versão do pacote é a do campo `Version` de `DEBIAN/control`. Os schemas XSD da NF-e são copiados do ACBr
(`Exemplos/ACBrDFe/Schemas/NFe`) para `/usr/share/nfestudio/Schemas`; se o ACBr não estiver em `/opt/acbr`,
informe a pasta na variável `ACBR_DIR`.

As dependências das bibliotecas ligadas ao binário (`${shlibs:Depends}`) são calculadas pelo `dpkg-shlibdeps`.
As carregadas em tempo de execução não são detectadas por ele e ficam fixas no `DEBIAN/control`:

| Pacote                      | Uso                                                                        |
|-----------------------------|----------------------------------------------------------------------------|
| `libsqlite3-0`              | Banco de dados (Zeos)                                                      |
| `libssl3t64` \| `libssl3`   | Certificado, assinatura e comunicação com a SEFAZ (ACBr)                   |
| `libxml2-dev`               | Assinatura e validação de XML; o ACBr abre `libxml2.so`, que só existe no `-dev` |
| `xdg-utils`                 | Abertura de pastas e arquivos (`xdg-open`)                                 |
| `fonts-liberation` (recomendado) | Equivalentes métricos de Arial, Times New Roman e Courier New, usadas na DANFE |
| `cups` (sugerido)           | Impressão                                                                  |

**.rpm**:

```sh
cp bin/linux64/nfestudio packaging/linux64/common/nfestudio.desktop \
   images/icons/nfestudio.png packaging/linux64/rpm/SOURCES/
rpmbuild -bb --define "_topdir $PWD/packaging/linux64/rpm" packaging/linux64/rpm/SPECS/nfestudio.spec
mv packaging/linux64/rpm/RPMS/x86_64/*.rpm dist/
```
