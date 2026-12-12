# ulog

Log do aplicativo em arquivo texto: exceções, eventos dos procedimentos e informações de diagnóstico. A unit
não tem classe pública: expõe procedimentos globais, usados pelas demais units com uma origem
(ex.: `'frmMain'`, `'ProcessadorNFe'`) que identifica quem registrou a mensagem.

## Níveis e modos

```pascal
TNivelLog = (nlErro, nlAviso, nlInfo, nlVerboso, nlDebug);
TModoLog = (mlNormal, mlVerboso, mlDebug);
```

| Modo        | Log principal                     | Log de debug                                         |
|-------------|-----------------------------------|------------------------------------------------------|
| `mlNormal`  | `ERRO`, `AVISO`, `INFO`           | não é gerado                                         |
| `mlVerboso` | + `VERBOSO` (etapas dos procedimentos) | não é gerado                                    |
| `mlDebug`   | igual ao verboso                  | todos os níveis, rastro das exceções, toda exceção levantada (mesmo tratada), SQL e log do ACBr |

O nível `DEBUG` nunca vai para o log principal, para mantê-lo legível.

O modo vem da seção `[Log] Modo` do INI (0 = normal, 1 = verboso, 2 = debug), configurável na aba Geral do
`frmConfig`, e é aplicado por `frmMain.CarregarConfiguracoes` com `DefinirModoLog`. Os parâmetros de linha de
comando `--verbose` e `--debug` prevalecem sobre um modo menos detalhado do INI e já valem desde a
inicialização da unit, antes de o INI ser lido (útil para diagnosticar falhas na abertura).

## Local dos arquivos

Sem privilégios administrativos, na pasta de dados do usuário:

| Plataforma | Pasta                                                                  |
|------------|------------------------------------------------------------------------|
| Linux      | `$XDG_STATE_HOME/nfestudio/logs/`, ou `~/.local/state/nfestudio/logs/` (XDG Base Directory: logs são "state data") |
| Windows    | `%LOCALAPPDATA%\nfestudio\Logs\`                                       |
| macOS      | `~/Library/Logs/nfestudio/`                                            |

O nome da pasta e dos arquivos é o nome do executável (o mesmo critério do INI em `ufrmmain.ArquivoIni`): o
projeto de testes grava em `nfestudiotests`.

- Log principal: `nfestudio-AAAA-MM-DD.log`
- Log de debug: `nfestudio-debug-AAAA-MM-DD.log`

Um arquivo por dia; na inicialização são apagados os `nfestudio-*.log` com mais de `LOG_DIAS_RETENCAO` (30)
dias. Cada linha é aberta, gravada e fechada (com compartilhamento liberado), para nada se perder num
encerramento abrupto e para o arquivo poder ser lido com o aplicativo aberto.

## Formato

```
2026-12-12 14:03:21.123 ERRO    [ProcessadorNFe] Leitura de /tmp/nota.xml: EACBrNFeException: ...
2026-12-12 14:03:21.123 DEBUG   [T140089788862208] [SQL] lcExecute: PRAGMA cache_size = 10000
```

Data/hora com milissegundos, nível, (no log de debug) o id da thread, origem e mensagem. Mensagens com várias
linhas continuam nas linhas seguintes com recuo de 4 espaços.

## Exceções

- **Tratadas pelo código do projeto**: cada bloco `except` que trata a exceção chama `LogExcecao(E, Origem,
  Contexto)`, que grava `ERRO` com a classe e a mensagem; no modo debug o log de debug recebe também o
  rastro (`ExceptAddr`/`ExceptFrames`, válidos só dentro do bloco `except`).
- **Não tratadas**: um handler registrado com `Application.AddOnExceptionHandler` grava `ERRO` com o rastro
  também no log principal (é falha do aplicativo) e chama `Application.ShowException`, pois com um handler
  registrado o LCL deixa de exibir o diálogo padrão. As exceções fora do loop de mensagens (ex.: na criação
  dos forms em `nfestudio.lpr`) também chegam aqui, pelo `ExceptProc` instalado pelo LCL.
- **Todas as levantadas** (modo debug): o hook `RaiseProc` da RTL, chamado a cada `raise`, grava em `DEBUG`
  a exceção e o rastro, inclusive as que o ACBr, o Zeos ou o próprio projeto tratam sem registrar (ex.: a
  conversão de data digitada em `ufrmemissaonfe`). O hook anterior é encadeado.

O rastro só traz função e linha com informação de depuração (`-gl`, ativada nos modos Debug do
`nfestudio.lpi`); nos modos Release traz apenas endereços.

Falhas ao gravar o log (disco cheio, sem permissão) são ignoradas. Uma variável `threadvar` impede que uma
exceção levantada durante a gravação seja registrada de novo pelo `RaiseProc`, em recursão.

## Procedimentos

| Procedimento | Descrição |
|---|---|
| `LogErro(Origem, Mensagem)` | Grava `ERRO` |
| `LogAviso(Origem, Mensagem)` | Grava `AVISO` |
| `LogInfo(Origem, Mensagem)` | Grava `INFO` |
| `LogVerboso(Origem, Mensagem)` | Grava `VERBOSO` nos modos verboso e debug |
| `LogDebug(Origem, Mensagem)` | Grava `DEBUG` no log de debug, só no modo debug |
| `LogExcecao(E, Origem, Contexto = '')` | Grava `ERRO` com `Contexto: Classe: Mensagem`; rastro no log de debug |
| `LogAtivo(Nivel)` | Indica se o nível é gravado no modo atual; use para evitar montar mensagens de debug caras |
| `DefinirModoLog(Modo)` | Aplica o modo do INI, respeitando `--verbose`/`--debug`. Ao entrar no modo debug registra o ambiente (executável, parâmetros, plataforma, FPC, data de compilação, PID, pastas) |
| `IniciarLog(Pasta, Modo)` | Define pasta (vazia = padrão) e modo exatos, sem considerar a linha de comando. Usado pelos testes |
| `ModoLog` / `ModoLogLinhaComando` | Modo atual / modo pedido na linha de comando |
| `PastaLogs` / `PastaLogsPadrao` | Pasta atual / pasta padrão da plataforma, com separador no final |
| `ArquivoLog` / `ArquivoLogDebug` | Arquivos do dia atual |
| `LimparLogsAntigos(DiasRetencao)` | Apaga os logs do aplicativo mais antigos que o número de dias |
| `LerModoLogIni(Ini)` / `GravarModoLogIni(Ini, Modo)` | Lê/grava `[Log] Modo`; valor ausente ou inválido é `mlNormal` |

## Ciclo de vida

- `initialization`: pasta padrão, modo da linha de comando, limpeza dos logs antigos, linha `INFO` "Sessão
  iniciada" (com o modo), ambiente se em debug, instalação do `RaiseProc` e do handler da `Application`.
- `finalization`: linha "Sessão encerrada", remoção dos hooks.

## Integração no projeto

| Unit | O que registra |
|---|---|
| `ufrmmain` | Carga de configurações (resumo sem senhas no debug), banco, menus, importação, SAE, teste de SEFAZ, impressão da DANFE, filtros/busca (debug); `OnGerarLog` do `ACBrNFe1` no debug |
| `ufrmconfig` | Grupo "Log" da aba Geral: modo, pasta e botão para abri-la |
| `udmdnfe` | Criação das tabelas; todo SQL executado no debug, pelo `monSQL` (`TZSQLMonitor`) |
| `uprocessadornfe` | Início/fim da importação, arquivos ignorados, falhas de leitura/gravação, consulta de protocolo |
| `uemissaonfe` | Abertura/gravação de XML, resultado da validação, etapas e resultado da emissão |
| `ufrmemissaonfe` | Início da emissão; `OnGerarLog` do `ACBrNFe1` no debug |
| `usaenfce` | Listagem (cada consulta no debug), download (cada chave no debug) e falhas por chave |
| `ufrmsaenfce`, `ufrmnfedetalhes` | Exceções tratadas nos botões |

## Testes

`tests/tstlog.pas` (projeto `tests/nfestudiotests.lpi`). Usa uma pasta temporária com `IniciarLog` e restaura
a pasta e o modo anteriores no `TearDown`. Confere a pasta padrão e os nomes dos arquivos, o que cada modo grava
em cada arquivo, `LogAtivo`, `LogExcecao` com contexto e com rastro só no debug, o registro das exceções
levantadas somente no modo debug, o recuo das mensagens com várias linhas, a leitura/gravação do modo no INI,
a limpeza dos logs antigos (sem apagar arquivos de outros programas) e que falhas de gravação não levantam
exceção. O handler de exceções não tratadas não é testado: ele exibe o diálogo modal do LCL.
