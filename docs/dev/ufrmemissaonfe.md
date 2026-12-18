# ufrmemissaonfe

Formulário de emissão de NF-e/NFC-e: edição da nota em abas, abertura e gravação de XML (inclusive rascunho, sem
emitir), validação e envio à SEFAZ. As regras ficam no [uemissaonfe](uemissaonfe.md). O form só transfere os dados
entre os controles e o `TNFe`.

## TfrmEmissaoNFe

### Uso

```pascal
TfrmEmissaoNFe.Exibir(ArquivoIni);
```

Chamado pelo botão **Emitir NF-e/NFC-e** do menu do [frmMain](ufrmmain.md). `Exibir` cria o form e chama
`Iniciar(Ini)`, que:

1. Carrega no `ACBrNFe1` do form as mesmas configurações do frmMain (`Configuracoes.LerIni`): certificado, ambiente,
   UF, modelo, paths e opções do XML.
2. Configura o `ACBrConsultaCNPJ1` pela seção `[ConsultaCNPJ]` (`LerConfigConsultaCNPJ`, ver abaixo).
3. Cria uma nota nova com `TEmissaoNFe.NovaNota`, que preenche o emitente pela seção `[Emitente]` do INI.
4. Mostra a nota (`CarregarTela`) e abre em modal.

### Consulta do CNPJ do destinatário

Ao sair de `edtDestCNPJCPF` (`edtDestCNPJCPFExit`), o documento é validado pelo `ACBrValidador1` (11 dígitos = CPF,
14 = CNPJ). Para CNPJ, o usuário pode consultar os dados online pelo `ACBrConsultaCNPJ1`, que preenche nome, IE,
e-mail, endereço, município, UF (`IndiceDaUF`), CEP e telefone. Em seguida chama `cbxDestUFChange`, já que mudar
`ItemIndex` por código não dispara `OnChange`, para atualizar o destino da operação.

`LerConfigConsultaCNPJ(Ini)` lê a seção `[ConsultaCNPJ]` gravada pelo [frmConfig](ufrmconfig.md): `Provedor`,
`Usuario`, `Senha`, `DefasagemMaximo`, `PesquisarIBGE` e `IniServicos`. Chaves ausentes mantêm o valor do `.lfm`,
exceto `IniServicos`: vazio faz o ACBr usar `ACBrConsultaCNPJServicos.ini` na pasta do executável (o `.lfm` não fixa
caminho). A `Senha` é decodificada como a senha do certificado no ACBr: Base64 e, se houver `ChaveCryptINI`,
`StrCrypt`. O proxy não tem chaves próprias: é copiado de `ACBrNFe1.Configuracoes.WebServices` (seção `Proxy`, aba
WebServices do frmConfig).

### Barra de ferramentas

| Botão | Ação |
|-------|------|
| Nova nota | Confirma e descarta a nota atual, criando outra a partir da configuração |
| Abrir XML | `AbrirArquivo`: carrega rascunho, nota assinada ou autorizada (`nfeProc`) |
| Salvar XML | `SalvarArquivo`: grava o XML sem assinatura, mesmo com pendências |
| Validar | `ValidarNota`: regras próprias e do ACBr; o resultado vai para a aba Validação |
| Emitir | Valida; sem erros, confirma (modelo, número, série e ambiente) e chama `TEmissaoNFe.Emitir`; mostra chave e protocolo ou o motivo da rejeição |

O rodapé (`lblSituacao`) indica rascunho ou nota autorizada (com protocolo). Alterar uma nota autorizada exige nova
emissão.

### Abas

| Aba | Conteúdo |
|-----|----------|
| Identificação | Modelo, série, número, código numérico (0 = automático), natureza, datas, tipo, finalidade, destino, consumidor final, presença, DANFE, tipo de emissão, ambiente, município do fato gerador; contingência; intermediador; tipo de nota de crédito/débito e município do IBS (reforma tributária); compra governamental (tipo de ente, percentual de redução e tipo de operação, `Ide.gCompraGov`) |
| Emitente | Identificação, CRT e endereço; botão **Recarregar dados da configuração** (`PreencherEmitente`) |
| Destinatário | Identificação (CNPJ/CPF ou estrangeiro, indicador de IE, IE, SUFRAMA, IM, e-mail) e endereço |
| Itens | Grade de itens (`grdItens`, somente leitura), botões novo/excluir/calcular e o editor do item selecionado em abas: Produto (com valor unitário líquido e valor líquido, NT 2026.008), ICMS (com ST, crédito do Simples, desoneração e ICMS previsto no pagamento antecipado), IPI, PIS/COFINS, IBS/CBS e Devolução |
| Transporte | Modalidade do frete, transportadora, veículo e volumes (`grdVolumes`) |
| Pagamento e cobrança | Pagamentos (`grdPagamentos`), fatura e duplicatas (`grdDuplicatas`) |
| Referências | Documentos referenciados (`grdReferencias`): NF-e/NFC-e, CT-e, NF modelo 1/1A, NF de produtor e cupom fiscal |
| Informações adicionais | Informações ao Fisco e complementares |
| Totais | Totais calculados (somente leitura), recalculados ao abrir a aba, inclusive o total líquido dos produtos (`vProdLiqTot`) |
| Validação | Erros e avisos da última validação |

### Combos e grades com códigos

Os itens de combos e das colunas com lista (`PickList`) usam o formato `código - descrição` com o código oficial do
leiaute (ex.: `4 - Devolução de mercadoria`, `03 - Cartão de crédito`). A conversão usa as funções `XxxToStr` e
`StrToXxx` do ACBr, e não a ordem dos enumerados. Itens sem código (ex.: `Não informado`) valem vazio.

| Função | Descrição |
|--------|-----------|
| `CodigoDoTexto(Texto)` | Código antes de `' - '` (vazio se não houver) |
| `CodigoSelecionado(Combo)` | Código do item selecionado |
| `IndiceDoCodigo(Itens, Codigo)` | Índice do item com o código (o código vazio encontra o item sem código) |
| `IndiceDaUF(Itens, UF)` | Índice do item com a sigla da UF (ignora espaços e caixa; -1 se não existir) |
| `SelecionarCodigo(Combo, Codigo)` | Seleciona pelo código (nenhum item se não existir) |
| `ValorDoTexto(Texto)` | Número digitado em grade: aceita vírgula (com ponto de milhar) ou ponto decimal |

Um combo sem seleção não altera o valor da nota. Assim, um valor carregado do XML que não está na lista (ex.: CST de
partilha) é mantido.

Nas grades, linhas totalmente vazias são ignoradas e as datas usam `dd/mm/aaaa`. Na de pagamentos, os dados de cartão
(CNPJ, bandeira e autorização) só são gravados com o tipo de integração informado. Na de referências, uma linha sem
tipo é tratada como NF-e/NFC-e.

### Reações na tela

| Controle | Reação |
|----------|--------|
| Modelo (`cbxIdeModeloChange`) | `AplicarRegrasModelo` e recarrega a tela |
| Finalidade (`cbxIdeFinNFeChange`) | `AplicarRegrasFinalidade`; em complementar e devolução abre a aba Referências |
| UF do destinatário (`cbxDestUFChange`) | `DefinirDestinoOperacao` |
| CRT (`cbxEmitCRTChange`) | Alterna CST/CSOSN e campos do crédito do Simples |
| Tipo de emissão, intermediador, indicador de IE, tipo de débito, ente governamental e tipo de operação governamental (`cbxAjustarTelaChange`) | Habilita contingência, dados do intermediador, IE do destinatário, redução e tipo de operação da compra governamental (só com o ente informado) e o ICMS previsto |
| ICMS previsto (`chkICMSPrevistoChange`) | `AjustarICMSPrevisto` |

### ICMS previsto no pagamento antecipado (NT 2026.008)

O grupo **Pagamento antecipado** da aba ICMS do item tem `chkICMSPrevisto` e o valor `speICMSVICMSPrevisto`. No ACBr
o grupo `ICMSPrevistoPagtoAntecip` é indicado pelo CST `cstICMSPrevisto`, que não está nos combos de CST/CSOSN:

- `CarregarItem` marca a caixa quando o CST do item é `cstICMSPrevisto`.
- `LerItem`, com a caixa marcada, grava `CST = cstICMSPrevisto` e `vICMSPrevisto` (vale nos dois regimes). Desmarcada
  em um item que tinha o grupo, volta ao CST padrão do regime (`cst00` no normal, vazio no Simples) e zera o valor.
- `AjustarICMSPrevisto` (chamado por `AjustarTela`, `CarregarItem` e pela caixa) só habilita a caixa na NF-e com
  `EhPagamentoAntecipado` (débito 06 ou tipo de operação governamental 4), ou se já estiver marcada, para poder desmarcar. Marcada, desabilita os grupos
  ICMS, ICMS-ST e Simples/desoneração, que o grupo NB01 substitui.

`AjustarTela` também esconde, na NFC-e, a aba Referências e a aba IPI do item, e desabilita fatura, duplicatas, IE e
SUFRAMA do destinatário e IE-ST do emitente. A aba Devolução do item só aparece na finalidade 4. O editor de item só
fica habilitado quando há itens.

### Fluxo de dados

- `CarregarTela`: `TNFe` → controles (`Carregar*`). Durante a carga `FCarregando` impede que eventos `OnChange`
  releiam a tela.
- `LerTela`: controles → `TNFe` (`Ler*`). Grava antes o item em edição e atualiza `Ide.cUF` pela UF do emitente.
- Os grupos de campos simples são gravados no próprio `TNFe`, então informações carregadas do XML sem campo na tela
  (ex.: retirada, entrega, autXML, combustível) são preservadas. As coleções das grades (pagamentos, volumes,
  duplicatas e referências) são refeitas a partir das grades, e campos sem coluna (ex.: lacres) se perdem.
- Item: `SelecionarItem` grava o item em edição quando o índice muda e carrega o novo. A troca de linha na grade faz o
  mesmo (`OnBeforeSelection`/`OnSelection`). `CarregarTela` reseleciona o item sem regravar o editor, pois a nota
  pode ter sido alterada pelas regras.
- **Calcular impostos do item** chama `TEmissaoNFe.CalcularItem`; **Novo item** chama `NovoItem` (padrões
  conforme tipo, destino e regime); **Excluir item** confirma e chama `ExcluirItem` (renumera).

### Métodos públicos

| Método | Descrição |
|--------|-----------|
| `Iniciar(Ini)` | Configuração do ACBr, nota nova e carga da tela |
| `CarregarTela` / `LerTela` | Nota ↔ controles |
| `SelecionarItem(Index)` / `ExcluirItem(Index)` | Seleção e exclusão de item |
| `AbrirArquivo(Arquivo)` / `SalvarArquivo(Arquivo)` | XML sem diálogos (usados pelos botões) |
| `ValidarNota` | Valida e preenche a aba Validação (que é ativada se houver erros ou avisos) |
| `Emissao` | O `TEmissaoNFe` do form |

### Fora do escopo do form

Grupos sem campos na tela, preservados quando vêm do XML: retirada/entrega, autorização de download (autXML),
exportação, compra, cana, responsável técnico, veículos novos, medicamentos, armas, combustíveis, rastreabilidade, II,
DIFAL (ICMSUFDest), ISSQN, PIS-ST/COFINS-ST, Imposto Seletivo e os grupos de diferimento/redução/crédito presumido do
IBS/CBS. A correção de nota autorizada por Carta de Correção (CC-e) é um evento e não faz parte deste form.

### Log

`Iniciar` registra `VERBOSO` (origem `frmEmissaoNFe`) com o INI usado. `ACBrNFe1GerarLog` (`OnGerarLog` do
`ACBrNFe1`, ligado no `.lfm`) repassa as mensagens do ACBr ao log de debug, sem alterar `Tratado`. As exceções
da emissão não são tratadas no form e chegam ao handler global da [ulog](ulog.md); a de conversão em
`DataDoTexto` só aparece no log de debug, como exceção levantada.

## Testes

`tests/tstfrmemissaonfe.pas` (projeto `tests/nfestudiotests.lpi`). Cria o form com um INI em memória e cobre: funções
de código e de valor, emitente na abertura, troca para NFC-e e de volta, devolução (pagamento 90 e aba de referências),
itens (novo, cálculo, troca de linha, exclusão e renumeração), CST/CSOSN conforme o regime, grades ↔ nota
(referência, duplicata, volume e cartão), XML salvo e reaberto pela tela, validação de nota incompleta, destino da
operação pela UF, conversão de sigla da UF em índice (`IndiceDaUF`), configuração do `ACBrConsultaCNPJ1` pelo INI,
valor líquido do item e total líquido, e ICMS previsto (habilitação pelo débito 06, gravação, recarga e retorno ao
CST do regime), e compra governamental (habilitação pelo ente, gravação, recarga e o tipo de operação 4 liberando o
ICMS previsto).

O `.lfm` e as declarações dos campos simples foram gerados a partir de uma especificação. Ao incluir um campo, siga o
padrão de um grupo existente: par `lbl`/controle no `TGroupBox` com `ChildSizing` de 4 controles por linha, mais a
linha correspondente em `Carregar*` e `Ler*`.
