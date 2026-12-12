# usaenfce

Listagem de chaves e download de XML de NFC-e pelo SAE NFC-e da SEFAZ-SP (Nota Técnica 2026.001), usando os
métodos `ObterListaChaves` e `ObterDownloadXml` do `TACBrNFe` (webservices `NFCeListagemChaves` e
`NFCeDownloadXML`).

Restrições do serviço:

- disponível somente para a UF `SP`;
- lista as NFC-e do CNPJ do certificado configurado no `ACBrNFe`;
- até 2000 chaves por consulta e período de até 100 dias;
- o download traz uma NFC-e por requisição (`nfeProc`) com seus eventos (`procEventoNFe`), de 0 a N;
- a SEFAZ limita o consumo por IP.

O ACBr exige os schemas `nfceListagemChaves_v1.00.xsd` e `nfceDownloadXML_v1.00.xsd` em
`Configuracoes.Arquivos.PathSchemas` (distribuídos em `Exemplos/ACBrDFe/Schemas/NFe` do ACBr).

## TSAENFCe

```pascal
TSAENFCe = class(TComponent)
```

### Propriedades

| Propriedade   | Tipo                | Descrição                                                                 |
|---------------|---------------------|---------------------------------------------------------------------------|
| `ACBrNFe`     | `TACBrNFe`          | Componente que acessa a SEFAZ, com certificado e UF configurados. Obrigatório; o vínculo é desfeito automaticamente se o componente for destruído (`FreeNotification`). |
| `Log`         | `TStrings`          | Chaves com falha no último `Baixar`, uma linha por chave (`chave: mensagem`). |
| `OnProgresso` | `TProgressoSAENFCe` | Chamado por `Baixar` antes de cada chave, com a posição atual (a partir de 1) e o total. |

```pascal
TProgressoSAENFCe = procedure(Atual, Total: integer) of object;
```

### Constantes

| Constante          | Valor  | Uso                                              |
|--------------------|--------|--------------------------------------------------|
| `SAE_UF`           | `'SP'` | Única UF atendida pelo serviço                   |
| `SAE_DIAS_MAXIMO`  | `100`  | Período máximo da listagem, em dias              |
| `SAE_MODELO_NFCE`  | `'65'` | Modelo exigido na chave do download              |

### ListarChaves

```pascal
function ListarChaves(DataInicial, DataFinal: TDateTime; Chaves: TStrings): integer;
```

Preenche `Chaves` com as chaves das NFC-e emitidas no período e retorna a quantidade. As chaves ficam
ordenadas e sem repetição.

- Gera exceção se `ACBrNFe` não estiver atribuído, se a UF configurada não for `SP`, se `DataInicial` não for
  anterior a `DataFinal` ou se o período passar de `SAE_DIAS_MAXIMO` dias. Nesses casos a SEFAZ não é consultada.
- Erros retornados pela SEFAZ (`cStat` fora de 100, 101, 107 e 200) chegam como exceção do ACBr com o `xMotivo`.
- **Paginação**: quando a SEFAZ retorna `cStat` 101 (`ListaIncompleta`, lista cortada em 2000 chaves), uma nova
  consulta é feita a partir de `dhEmisUltNfce` (emissão da última NFC-e retornada) até a mesma `DataFinal`, até
  a lista vir completa. Como a data tem precisão de minutos, as chaves desse minuto voltam na consulta seguinte
  e são descartadas como repetidas.
- Se a SEFAZ indicar lista incompleta sem avançar `dhEmisUltNfce` além do início da consulta, gera exceção em
  vez de repetir a mesma consulta indefinidamente.

### BaixarXML

```pascal
function BaixarXML(const Chave, Pasta: string): string;
```

Baixa a NFC-e `Chave` e grava os arquivos em `Pasta` (criada se não existir). Retorna o caminho do arquivo da nota.

| Arquivo                         | Conteúdo                                       |
|---------------------------------|------------------------------------------------|
| `<chave>-nfe.xml`               | `nfeProc` (nota com protocolo), importável pelo [uprocessadornfe](uprocessadornfe.md) |
| `<Id do evento>-procEventoNFe.xml` | cada `procEventoNFe` retornado (ex.: cancelamento). Sem `Id`, `<chave>-<n>-procEventoNFe.xml` |

- Gera exceção, sem consultar a SEFAZ, se `ACBrNFe` não estiver atribuído, se a UF não for `SP` ou se a chave
  não tiver 44 dígitos ou não for do modelo 65 (posições 21-22).
- Gera exceção se a SEFAZ não retornar o `nfeProc` (mensagem com `cStat` e `xMotivo`).
- O ACBr entrega o `nfeProc`/`procEventoNFe` recortado do retorno, sem o namespace herdado do elemento pai.
  Antes de gravar, `IncluirNamespace` acrescenta `xmlns="http://www.portalfiscal.inf.br/nfe"` ao elemento raiz
  (quando ausente) e a declaração `<?xml version="1.0" encoding="UTF-8"?>`.
- Independentemente desta unit, o próprio ACBr também grava os documentos baixados nas pastas de NFe/eventos
  quando `Configuracoes.Arquivos.Salvar` está ativo.

### Baixar

```pascal
function Baixar(Chaves: TStrings; const Pasta: string): integer;
```

Chama `BaixarXML` para cada chave e retorna a quantidade baixada. Uma chave com erro não interrompe as demais:
a falha é registrada em `Log`. Erros de configuração (`ACBrNFe` ausente, UF diferente de `SP`) geram exceção
antes do primeiro download. Chama `OnProgresso` antes de cada chave.

### Pontos de extensão para testes

```pascal
function ConsultarListagem(DataInicial, DataFinal: TDateTime): TRetObterDFe; virtual;
function ConsultarDownload(const Chave: string): TRetObterDFe; virtual;
```

Protegidos. Executam `ACBrNFe.ObterListaChaves`/`ACBrNFe.ObterDownloadXml` e retornam
`ACBrNFe.WebServices.ObterDFe.retObterDFe`. São sobrescritos nos testes para não acessar a SEFAZ.

### Log

Usa a [ulog](ulog.md) com a origem `SAENFCe`: `VERBOSO` no início da listagem e do download, `INFO` com os
totais ao final, `DEBUG` com cada consulta da listagem (`cStat`, quantidade de chaves e se veio incompleta) e
cada download (chave, arquivo e eventos) e `ERRO` (`LogExcecao`) para cada chave com falha em `Baixar`.

## Testes

`tests/tstsaenfce.pas` (projeto `tests/nfestudiotests.lpi`). Usa `TSAENFCeMock`, que sobrescreve
`ConsultarListagem` (devolve páginas configuradas com `AdicionarPagina`, registrando as datas de cada consulta) e
`ConsultarDownload` (devolve `XMLNFe` e um evento opcional, ou `cStat` 217 sem XML).

Cobre: listagem em página única e paginada (cStat 101, repetição de chaves, data de início da segunda consulta),
proteção contra paginação sem avanço, validações de UF, período e chave sem chamada à SEFAZ, gravação da nota e do
evento com namespace (o arquivo gravado é lido pelo ACBr), falha sem XML, registro de falhas em `Log` com progresso
e desvinculação do `ACBrNFe` destruído.
