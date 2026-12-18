# uemissaonfe

Regras de negócio da emissão de NF-e (modelo 55) e NFC-e (modelo 65), sem interface: montagem da nota,
regras automáticas por modelo e finalidade, cálculo de impostos e totais, validação, XML e envio à SEFAZ.
É usada pelo [frmEmissaoNFe](ufrmemissaonfe.md) e pode ser testada sem tela.

## TEmissaoNFe

```pascal
TEmissaoNFe = class(TComponent)
```

Trabalha sobre a primeira nota de `ACBrNFe.NotasFiscais` (propriedade `NFe`). O vínculo com o `TACBrNFe` é desfeito
automaticamente se o componente for destruído (`FreeNotification`). Sem `ACBrNFe` ou sem nota carregada, os métodos
geram exceção.

### Nova nota e emitente

| Método | Descrição |
|--------|-----------|
| `NovaNota(Ini)` | Limpa `NotasFiscais` e cria uma nota com: versão, modelo (`Geral.ModeloDF`), tipo de emissão (`Geral.FormaEmissao`) e ambiente (`WebServices.Ambiente`) da configuração do `ACBrNFe`; série 1, número 1, `cNF = 0`, natureza `VENDA`, saída interna presencial, finalidade normal, `verProc = NFeStudio`, sem frete. Chama `PreencherEmitente` e `AplicarRegrasModelo`. |
| `PreencherEmitente(Ini)` | Lê a seção `[Emitente]` do INI (mesmas chaves do [frmConfig](ufrmconfig.md)) para `NFe.Emit`, com país 1058/BRASIL. Também define `Ide.cUF` e `Ide.cMunFG` a partir da UF e do município do emitente. IEST, IM e CNAE não existem na configuração e são mantidos. |

`cNF = 0` faz o ACBr gerar o código numérico aleatório ao montar a chave (`GerarChaveAcesso`). A chave, o `cNF` e o
`cDV` são preenchidos em cada `GerarXML`.

### Regras automáticas

| Método | Quando usar | O que faz |
|--------|-------------|-----------|
| `AplicarRegrasModelo` | Ao trocar o modelo | **NFC-e:** saída (706), interna (707), consumidor final (716), finalidade normal (715), sem data de saída (705), presença 1 ou 4 (717), DANFE 4 ou 5 (709), emissão normal ou off-line (782/783), sem referências (708), destinatário não contribuinte e sem IE/SUFRAMA (729/730), sem IE-ST (718), sem frete na venda presencial (753) e sem cobrança (760). **NF-e:** DANFE NFC-e vira retrato (710), entrega a domicílio vira presencial (794) e off-line vira normal (711). |
| `AplicarRegrasFinalidade` | Ao trocar a finalidade | Ajuste e devolução: substitui os pagamentos por um único "90 - Sem pagamento" (MOC YA02-20, rejeição 871). Fora da nota de débito/crédito limpa `tpNFDebito`/`tpNFCredito`; fora da devolução zera `pDevol` e `vIPIDevol` dos itens. |
| `DefinirDestinoOperacao` | Ao trocar a UF do destinatário (só NF-e) | `EX` → exterior; mesma UF do emitente ou venda presencial → interna (venda presencial a não residente, rejeição 773); demais → interestadual. |

### Itens

| Método | Descrição |
|--------|-----------|
| `NovoItem` | Adiciona um item numerado, com `SEM GTIN` e `indTot = 1`. Repete CFOP, origem, CST/CSOSN, modalidade e alíquotas de ICMS/PIS/COFINS do item anterior. No primeiro item: CFOP 1102 (entrada), 5102, 6102 ou 7102 (saída interna, interestadual ou exterior); regime normal CST 00 e PIS/COFINS 01; Simples Nacional CSOSN 102 e PIS/COFINS 49. |
| `RenumerarItens` | Refaz `nItem` em sequência após exclusões. |
| `CalcularItem(Det)` | Calcula os valores do item a partir das quantidades e alíquotas informadas (ver abaixo). |

`CalcularItem`:

- `vProd = qCom × vUnCom` quando quantidade e unitário são maiores que zero (a complementar de valor mantém o `vProd` informado).
- `vProdLiq = qCom × vUnComLiq` quando o valor unitário líquido (sem tributos, NT 2026.008) é informado. O unitário
  líquido não é calculado: depende de quais tributos compõem o preço e deve ser informado.
- Sem unidade tributável própria, `uTrib`/`qTrib`/`vUnTrib` repetem os comerciais (rejeição 630).
- Base = `vProd − vDesc + vFrete + vSeg + vOutro`.
- ICMS próprio só para CST 00, 10, 20, 51, 70 e 90 (CSOSN 900 no Simples): `vBC = Base × (1 − pRedBC%)`, `vICMS = vBC × pICMS%`; FCP sobre a mesma base.
- Crédito do Simples (`vCredICMSSN`) para CSOSN 101, 201 e 900.
- IPI: `vBC = vProd + frete + seguro + outros`, `vIPI = vBC × pIPI%`.
- ICMS-ST para CST 10, 30, 70 e 90 (CSOSN 201, 202, 203 e 900): `vBCST = (Base + vIPI) × (1 + MVA%) × (1 − pRedBCST%)`, `vICMSST = vBCST × pICMSST% − vICMS` (nunca negativo).
- PIS, COFINS, IBS estadual, IBS municipal e CBS: sobre a Base, quando a alíquota é maior que zero.
- Item com o grupo ICMS previsto no pagamento antecipado (CST `cstICMSPrevisto`, ver abaixo): não calcula ICMS nem
  ICMS-ST e zera base, ICMS, FCP, ST, crédito do Simples e desoneração, que não existem no XML desse grupo.
- Valores arredondados com `RoundABNT` em 2 casas.

As bases de PIS/COFINS e IBS/CBS são simplificadas (não excluem o ICMS nem outros tributos). Para operações em que a
legislação exige outra base, ajuste os valores do item depois de calcular.

### Totais

`CalcularTotais` refaz `Total.ICMSTot` e `Total.IBSCBSTot` a partir dos itens, com as mesmas regras de soma do
`ValidarRegrasdeNegocios` do ACBr (rejeições 531 a 610):

- Frete, seguro, outros, desconto, II, IPI, IPI devolvido, ICMS desonerado, PIS, COFINS, tributos aproximados e IBS/CBS
  somam todos os itens.
- vBC, vICMS, vBCST, vST, FCP, FCP-ST e vProd somam só os itens com `indTot = 1`.
- `vNF = vProd + vST + vFrete + vSeg + vOutro + vII + vIPI + vFCPST + vIPIDevol − vDesc − vICMSDeson`.
- Na finalidade normal, `pag.vTroco` recebe o que os pagamentos excederem `vNF`.
- `Total.vProdLiqTot` soma o `vProdLiq` de todos os itens, inclusive os com `indTot = 0` (regra W01a-20). Com zero o
  ACBr não gera a tag.

### NT 2026.008 (valor líquido e ICMS previsto)

O ACBr já gera e lê as tags da NT; as regras de validação são feitas aqui (ver Validação).

| Campo (tag) | No ACBr | Observação |
|-------------|---------|------------|
| `vUnComLiq` (I11b) e `vProdLiq` (I11c) | `Det.Prod.vUnComLiq` / `vProdLiq` | Opcionais por enquanto (I11c-10 é implementação futura); o ACBr só gera cada tag com valor diferente de zero |
| `vProdLiqTot` (W01a) | `Total.vProdLiqTot` | Calculado por `CalcularTotais` |
| `ICMSPrevistoPagtoAntecip/vICMSPrevisto` (NB01/NB02) | `ICMS.CST = cstICMSPrevisto` e `ICMS.vICMSPrevisto` | Substitui o grupo ICMS do item, em qualquer regime; informe 0 quando não houver ICMS no fornecimento |

`EhPagamentoAntecipado(NFe)` indica os cenários do grupo NB01: nota de débito `tpNFDebito = 06 - Pagamento
antecipado` ou `gCompraGov.tpOperGov = 4 - Recebimento do pagamento com fornecimento posterior`. Na nota de débito 06
o ACBr gera o ICMS do item somente com esse grupo (regra B25-80, exceção 4).

As regras VB01-10/VB01-20 (composição do `vItem`) são implementação futura na NT e não são verificadas.

### XML

| Método | Descrição |
|--------|-----------|
| `CarregarXML(Arquivo)` | Carrega NF-e/NFC-e, assinada, autorizada (`nfeProc`) ou rascunho. Num lote (`enviNFe`) mantém só a primeira nota. Arquivo sem nota gera exceção. |
| `SalvarXML(Arquivo)` | Gera o XML **sem assinatura** e grava, mesmo com pendências de validação (rascunho). |

O XML segue as opções do `ACBrNFe`, por exemplo `RetirarAcentos` e, em homologação, a troca do nome do destinatário
por "NF-E EMITIDA EM AMBIENTE DE HOMOLOGACAO - SEM VALOR FISCAL".

### Validação

```pascal
function Validar(Erros, Avisos: TStrings): Boolean;
```

Retorna `True` sem erros. Os avisos não bloqueiam. Mensagens no formato `Grupo: mensagem`.

Regras próprias (complementam as do ACBr):

| Grupo | Regra |
|-------|-------|
| Identificação | Natureza obrigatória; número 1 a 999.999.999; série 0 a 999; data de emissão; saída/entrada não anterior à emissão |
| Identificação | Contingência (tipo de emissão diferente de normal) exige data/hora de entrada e justificativa de 15 a 256 caracteres |
| Identificação | Intermediador: obrigatório o indicador nas operações não presenciais (presença 2, 3, 4 e 9) e proibido nas demais; com intermediador, CNPJ válido e identificador obrigatórios |
| Identificação | Nota de crédito/débito exige o tipo de crédito/débito e é exclusiva da NF-e |
| Compra governamental | Com qualquer campo de `Ide.gCompraGov` informado: tipo de ente (`tpEnteGov`), tipo de operação (`tpOperGov`) e percentual de redução (`pRedutor`) maior que 0 e até 100. O ACBr só gera o grupo com `pRedutor > 0`; sem ele o `tpOperGov` não chega ao XML |
| Emitente | CNPJ/CPF válido, razão social, IE válida para a UF, endereço completo, município com 7 dígitos, UF válida |
| Destinatário | NF-e exige CNPJ/CPF ou identificação de estrangeiro (NFC-e aceita consumidor não identificado) |
| Destinatário | CNPJ/CPF válido e nome; contribuinte exige IE válida; isento não informa IE; não contribuinte exige consumidor final (rejeição 696) |
| Itens | De 1 a 990 itens; código, descrição, unidade; NCM com 8 dígitos (ou `00` para serviço); CFOP com 4 dígitos |
| Itens | Primeiro dígito do CFOP compatível com tipo e destino: entrada 1/2/3, saída 5/6/7; interna 1/5, interestadual 2/6, exterior 3/7 |
| Itens | Quantidade e valor unitário maiores que zero, exceto em complementar e ajuste |
| Itens | Percentual devolvido entre 0 e 100; IPI devolvido só na devolução |
| Itens (aviso) | Na devolução, CFOP fora da lista `CFOPS_DEVOLUCAO` |
| Pagamento | Ajuste só com "90 - Sem pagamento" (a devolução é validada pelo ACBr, 871); "90" com valor zero; "99 - Outros" com descrição; cartão de crédito/débito com tipo de integração |
| Itens | `vUnComLiq` e `vProdLiq` informados juntos (a sequência I11a do schema exige os dois) |
| Itens | I11c-20 (rejeição 1279): na finalidade normal, `vProdLiq` igual a `vUnComLiq × qCom`, com tolerância de 0,01 |
| Totais | W01a-10 (1282): item com `vProdLiq` exige `vProdLiqTot`; W01a-20 (1283): `vProdLiqTot` igual à soma dos `vProdLiq` |
| Itens | NB01-10 (1280): ICMS previsto não existe na NFC-e; NB01-20 (1280): só no pagamento antecipado (`EhPagamentoAntecipado`) |
| Itens | NB01-30 (1281): no pagamento antecipado da NF-e, item sem ICMS previsto. É **aviso** antes da vigência e **erro** com emissão a partir de 01/02/2027 em homologação e 01/03/2027 em produção |

Em seguida chama `GerarXML` (para montar a chave) e `NotaFiscal.ValidarRegrasdeNegocios` do ACBr. As rejeições
retornadas entram como erros do grupo `SEFAZ` (ex.: `SEFAZ: 321-Rejeição: NF-e devolução não possui NF referenciada`).
Entre outras, o ACBr verifica as regras da NFC-e, as referências da complementar (254, 255, 269, 678) e da devolução
(321), GTIN, NCM, CST incompatível com o destinatário, totais (531 a 610), pagamentos e troco (865 a 871), fatura e
duplicatas (851 a 902).

Nota sem itens não passa pelas regras do ACBr: a regra 321 lê `Det[0]` sem verificar a quantidade de itens e
geraria `EListError`. A falta de itens já é reportada por `ValidarItens`.

A lista `CFOPS_DEVOLUCAO` só gera aviso, pois os CFOPs aceitos na devolução variam com a legislação. Revise-a se
precisar de CFOPs específicos.

### Emissão

```pascal
function Emitir: TResultadoEmissao;
```

Gera o XML, chama `PrepararEnvio` (assina com o certificado e valida o schema) e `EnviarSEFAZ` (envio síncrono com
`ACBrNFe.Enviar(nNF, False, True)`, obrigatório na NFC-e). Retorna `cStat`/`xMotivo` do protocolo ou, sem
protocolo, do retorno do lote. Também retorna a chave e o número do protocolo. `Autorizada` é verdadeiro para
`cStat` 100 e 150. Erros de certificado, schema e comunicação são propagados como exceção.

A validação de regras não é feita aqui. Quem chama deve validar antes (o form chama `Validar`).

`PrepararEnvio` e `EnviarSEFAZ` são protegidos e virtuais para os testes substituírem certificado e webservice por
um mock.

### Funções

| Função | Descrição |
|--------|-----------|
| `EhCFOPDevolucao(CFOP)` | CFOP está em `CFOPS_DEVOLUCAO` |
| `EhSimplesNacional(NFe)` | CRT 1, 2 ou 4 (usa CSOSN no ICMS) |
| `EhPagamentoAntecipado(NFe)` | Débito 06 ou `tpOperGov` 4: cenários do grupo ICMS previsto (NT 2026.008) |

Constantes `MODELO_NFE` (55) e `MODELO_NFCE` (65).

### Log

Usa a [ulog](ulog.md) com a origem `EmissaoNFe`: `VERBOSO` ao abrir e salvar XML, no resultado da validação
(quantidade de erros e avisos) e nas etapas de `Emitir` (modelo/série/número e envio); `DEBUG` com a lista
de erros e avisos, a quantidade de notas do XML aberto e a chave gerada; `INFO` com a nota autorizada e o
protocolo; `AVISO` com a nota não autorizada (`cStat` - `xMotivo`). As exceções de `Emitir` seguem para o
chamador.

## Testes

`tests/tstemissaonfe.pas` (projeto `tests/nfestudiotests.lpi`). Usa um `TACBrNFe` configurado em homologação/SP,
um INI em memória com o emitente do XML de exemplo e `TEmissaoNFeMock`, que sobrescreve `PrepararEnvio` (sem
certificado) e `EnviarSEFAZ` (devolve o `cStat` configurado). Cobre: nova nota e emitente, regras de NFC-e/NF-e,
finalidade, destino da operação, padrões de item, cálculo (inclusive ST), totais e troco, nota válida segundo as
regras próprias e as do ACBr, CFOP incompatível, devolução sem referência, ajuste com pagamento, IE do destinatário,
intermediador, nota de crédito, XML salvo e recarregado e emissão autorizada e rejeitada. Da NT 2026.008: cálculo do
valor líquido e do total líquido, valor líquido gravado e relido do XML, regras I11c-20 (com tolerância e finalidade),
W01a-10, W01a-20 e o par `vUnComLiq`/`vProdLiq`; `EhPagamentoAntecipado`, cálculo do item com ICMS previsto, grupo
NB01 no XML, NB01-10, NB01-20 e NB01-30 (aviso e erro conforme data e ambiente). Compra governamental incompleta e
completa, com `tpOperGov` 4 e ICMS previsto no XML e relidos.
