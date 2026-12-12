# ufrmsaenfce

Form de listagem e download de XML de NFC-e pelo SAE NFC-e da SEFAZ-SP, aberto pelo botão
"Baixar XML NFC-e (SP)" do [frmMain](ufrmmain.md). A comunicação com a SEFAZ fica em [usaenfce](usaenfce.md).

## TfrmSAENFCe

```pascal
TfrmSAENFCe = class(TForm)
```

### Exibir

```pascal
class function Exibir(ACBrNFe: TACBrNFe; out PastaImportar: string): Boolean;
```

Cria o form, chama `Iniciar(ACBrNFe)`, mostra com `ShowModal` e o libera ao fechar. Retorna `True` quando XMLs
foram baixados com "Importar as notas baixadas para o banco" marcado; nesse caso `PastaImportar` é a pasta do
lote, que o `frmMain` importa com o `ProcessadorNFe`. Fechado de outra forma, retorna `False` e `PastaImportar`
vazio.

O `ACBrNFe` recebido é o do `frmMain`, já com certificado, UF, ambiente e schemas da configuração.

### Layout

| Área          | Componentes                                                                              |
|---------------|------------------------------------------------------------------------------------------|
| `pnlFiltro`   | `dtpDataInicial`, `dtpDataFinal` (data e hora, precisão de minutos), `btnListar`, `lblResumo` |
| `grdChaves`   | uma linha por chave: Baixar (checkbox), Chave de acesso, Série, Número, Situação          |
| `pnlDownload` | `edtPasta` (pasta de destino), `chkImportar`                                              |
| `pnlBotoes`   | `btnMarcarTodas`, `btnDesmarcarTodas`, `pgbProgresso`, `btnBaixar`, `btnFechar`           |

Período padrão: de ontem 00:00 até o momento da abertura. Pasta padrão:
`Configuracoes.Arquivos.DownloadDFe.PathDownload` + `NFCe` (vazia se o path de downloads não estiver configurado).

### Listagem (`btnListarClick`)

Chama `TSAENFCe.ListarChaves` com o período e preenche o grid com `PreencherGrid`. Erros (UF diferente de SP,
período inválido, falhas da SEFAZ) são exibidos em mensagem.

### PreencherGrid

```pascal
procedure PreencherGrid(Chaves: TStrings);
```

Para cada chave, mostra série (posições 23-25) e número (posições 26-34) sem zeros à esquerda e verifica se a nota
já está no banco (`dmdNFe.ObterXMLNFe` não vazio):

| Situação    | Coluna Baixar |
|-------------|---------------|
| `Importada` | desmarcada    |
| `Nova`      | marcada       |

`lblResumo` mostra o total de chaves e quantas ainda não foram importadas. A coluna Baixar usa
`ValueChecked = '1'` e `ValueUnchecked = '0'` (constantes `VALOR_MARCADO`/`VALOR_DESMARCADO`); as demais colunas
são somente leitura.

### ObterChavesMarcadas

```pascal
procedure ObterChavesMarcadas(Chaves: TStrings);
```

Substitui o conteúdo de `Chaves` pelas chaves marcadas no grid, na ordem do grid.

### Download (`btnBaixarClick`)

1. Exige ao menos uma chave marcada e a pasta preenchida.
2. Cria a subpasta do lote `<pasta>/<aaaammdd-hhnnss>`. Como a importação percorre a pasta inteira, a subpasta
   garante que somente as notas deste download sejam importadas.
3. Chama `TSAENFCe.Baixar`. Durante o download, `AtualizarProgresso` atualiza `pgbProgresso` e `lblResumo` e chama
   `Application.ProcessMessages`; os controles ficam desabilitados e `FormCloseQuery` impede fechar o form.
4. Mostra quantos XMLs foram baixados e onde; havendo falhas, lista as primeiras 10 (`MAXIMO_LINHAS_LOG`) e
   quantas restam.
5. Com ao menos um XML baixado e `chkImportar` marcado, fecha com `mrOK`, devolvendo a pasta do lote. Caso
   contrário o form continua aberto.

`btnFechar` (`Cancel = True`, `ModalResult = mrCancel`) fecha o form, assim como a tecla Esc.

### Log

Exceções da listagem e do download são registradas com `LogExcecao` (origem `frmSAENFCe`, ver
[ulog](ulog.md)) antes de exibir o `MessageDlg`.

## Testes

`tests/tstfrmsaenfce.pas` (projeto `tests/nfestudiotests.lpi`). Usa um banco SQLite temporário, com uma nota
gravada diretamente por `dmdNFe.cmdInsNFeCab`. Confere o período e a pasta padrão, a marcação das notas novas e a
situação das já importadas, série/número extraídos da chave, `ObterChavesMarcadas`, os botões de marcar/desmarcar
todas e o botão Fechar. A comunicação com a SEFAZ é testada em `tstsaenfce` (ver [usaenfce](usaenfce.md)).
