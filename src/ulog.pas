unit ulog;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, IniFiles;

type

  // nível de cada mensagem, do mais para o menos importante
  TNivelLog = (nlErro, nlAviso, nlInfo, nlVerboso, nlDebug);

  // mlNormal grava até nlInfo, mlVerboso até nlVerboso; mlDebug grava ainda um segundo arquivo com
  // todos os níveis, o rastro das exceções e as exceções levantadas mesmo que tratadas
  TModoLog = (mlNormal, mlVerboso, mlDebug);

const
  LOG_DIAS_RETENCAO = 30;
  LOG_SECAO_INI = 'Log';
  LOG_CHAVE_MODO = 'Modo';

procedure IniciarLog(const Pasta: string; Modo: TModoLog);
procedure DefinirModoLog(Modo: TModoLog);
function ModoLog: TModoLog;
function ModoLogLinhaComando: TModoLog;
function LogAtivo(Nivel: TNivelLog): Boolean;
function PastaLogs: string;
function PastaLogsPadrao: string;
function ArquivoLog: string;
function ArquivoLogDebug: string;
procedure LimparLogsAntigos(DiasRetencao: integer);
function LerModoLogIni(Ini: TCustomIniFile): TModoLog;
procedure GravarModoLogIni(Ini: TCustomIniFile; Modo: TModoLog);

procedure LogErro(const Origem, Mensagem: string);
procedure LogAviso(const Origem, Mensagem: string);
procedure LogInfo(const Origem, Mensagem: string);
procedure LogVerboso(const Origem, Mensagem: string);
procedure LogDebug(const Origem, Mensagem: string);
procedure LogExcecao(E: Exception; const Origem: string; const Contexto: string = '');

implementation

uses
  Forms;

const
  NOMES_NIVEL: array[TNivelLog] of string = ('ERRO', 'AVISO', 'INFO', 'VERBOSO', 'DEBUG');
  NOMES_MODO: array[TModoLog] of string = ('Normal', 'Verboso', 'Debug');
  // nível mais detalhado gravado no log principal; nlDebug fica só no log de debug
  NIVEL_MAXIMO: array[TModoLog] of TNivelLog = (nlInfo, nlVerboso, nlVerboso);
  PARAMETROS_MODO: array[TModoLog] of string = ('', '--verbose', '--debug');
  FORMATO_DATA_HORA = 'yyyy"-"mm"-"dd hh":"nn":"ss"."zzz';
  FORMATO_DATA_ARQUIVO = 'yyyy"-"mm"-"dd';
  RECUO = '    ';
  ORIGEM_APLICACAO = 'Aplicação';
  ORIGEM_EXCECAO = 'Exceção';

type

  { TTratadorExcecoes }

  // registrado na Application para gravar as exceções que chegam ao loop de mensagens sem tratamento;
  // as de fora do loop (ex.: na criação dos forms) também chegam aqui pelo ExceptProc do LCL
  TTratadorExcecoes = class
  public
    procedure TratarExcecao(Sender: TObject; E: Exception);
  end;

var
  SecaoLog: TRTLCriticalSection;
  PastaAtual: string;
  ModoAtual: TModoLog;
  ModoParametro: TModoLog;
  RaiseProcAnterior: TExceptProc;
  Tratador: TTratadorExcecoes;

threadvar
  // impede que uma exceção levantada ao gravar o log seja registrada pelo RaiseProc, em recursão
  Registrando: Boolean;

function NomeAplicacao: string;
begin
  // mesmo nome usado no INI (ufrmmain.ArquivoIni); ApplicationName do LCL devolve o Title
  Result := LowerCase(ChangeFileExt(ExtractFileName(ParamStr(0)), ''));
end;

function PastaLogsPadrao: string;
var
  Base: string;
begin
  {$IFDEF MSWINDOWS}
  // %LOCALAPPDATA%: dados do usuário que não acompanham o perfil móvel
  Base := GetEnvironmentVariable('LOCALAPPDATA');
  if Base = '' then
    Base := GetUserDir;
  Result := IncludeTrailingPathDelimiter(Base) + NomeAplicacao + PathDelim + 'Logs';
  {$ELSE}
  {$IFDEF DARWIN}
  Result := IncludeTrailingPathDelimiter(GetUserDir) + 'Library/Logs/' + NomeAplicacao;
  {$ELSE}
  // XDG Base Directory: logs são "state data"; caminhos relativos devem ser ignorados
  Base := GetEnvironmentVariable('XDG_STATE_HOME');
  if (Base = '') or (Base[1] <> '/') then
    Base := IncludeTrailingPathDelimiter(GetUserDir) + '.local/state';
  Result := IncludeTrailingPathDelimiter(Base) + NomeAplicacao + '/logs';
  {$ENDIF}
  {$ENDIF}
  Result := IncludeTrailingPathDelimiter(Result);
end;

function PastaLogs: string;
begin
  Result := PastaAtual;
end;

function ArquivoLog: string;
begin
  Result := PastaAtual + NomeAplicacao + '-' + FormatDateTime(FORMATO_DATA_ARQUIVO, Date) + '.log';
end;

function ArquivoLogDebug: string;
begin
  Result := PastaAtual + NomeAplicacao + '-debug-' + FormatDateTime(FORMATO_DATA_ARQUIVO, Date) + '.log';
end;

function ModoLog: TModoLog;
begin
  Result := ModoAtual;
end;

function ModoLogLinhaComando: TModoLog;
var
  I: integer;
  Modo: TModoLog;
begin
  Result := mlNormal;
  for I := 1 to ParamCount do
    for Modo := mlVerboso to mlDebug do
      if SameText(ParamStr(I), PARAMETROS_MODO[Modo]) and (Modo > Result) then
        Result := Modo;
end;

function LogAtivo(Nivel: TNivelLog): Boolean;
begin
  Result := (Nivel <= NIVEL_MAXIMO[ModoAtual]) or (ModoAtual = mlDebug);
end;

function IndentarLinhas(const Texto: string): string;
begin
  Result := StringReplace(AdjustLineBreaks(Texto, tlbsLF), #10, LineEnding + RECUO, [rfReplaceAll]);
end;

function FormatarLinha(Nivel: TNivelLog; const Origem, Mensagem: string; Debug: Boolean): string;
begin
  Result := FormatDateTime(FORMATO_DATA_HORA, Now) + ' ' + Format('%-7s', [NOMES_NIVEL[Nivel]]);
  if Debug then
    Result := Result + ' [T' + IntToStr(PtrUInt(GetCurrentThreadId)) + ']';
  if Origem <> '' then
    Result := Result + ' [' + Origem + ']';
  Result := Result + ' ' + IndentarLinhas(Mensagem) + LineEnding;
end;

procedure GravarTexto(const Arquivo, Texto: string);
var
  Fluxo: TFileStream;
begin
  // abre e fecha a cada linha: nada se perde se o aplicativo for encerrado de forma abrupta
  if FileExists(Arquivo) then
    Fluxo := TFileStream.Create(Arquivo, fmOpenWrite or fmShareDenyNone)
  else
  begin
    ForceDirectories(ExtractFileDir(Arquivo));
    Fluxo := TFileStream.Create(Arquivo, fmCreate or fmShareDenyNone);
  end;
  try
    Fluxo.Seek(0, soEnd);
    if Texto <> '' then
      Fluxo.WriteBuffer(Texto[1], Length(Texto));
  finally
    Fluxo.Free;
  end;
end;

procedure Registrar(Nivel: TNivelLog; const Origem, Mensagem, Rastro: string; RastroNoPrincipal: Boolean);
begin
  if Registrando then
    Exit;
  Registrando := True;
  try
    EnterCriticalSection(SecaoLog);
    try
      try
        if Nivel <= NIVEL_MAXIMO[ModoAtual] then
          if RastroNoPrincipal then
            GravarTexto(ArquivoLog, FormatarLinha(Nivel, Origem, Mensagem + Rastro, False))
          else
            GravarTexto(ArquivoLog, FormatarLinha(Nivel, Origem, Mensagem, False));
        if ModoAtual = mlDebug then
          GravarTexto(ArquivoLogDebug, FormatarLinha(Nivel, Origem, Mensagem + Rastro, True));
      except
        // falha ao gravar o log (disco cheio, sem permissão) não pode interromper o aplicativo
      end;
    finally
      LeaveCriticalSection(SecaoLog);
    end;
  finally
    Registrando := False;
  end;
end;

function DescreverObjeto(Obj: TObject): string;
begin
  if Obj is Exception then
    Result := Obj.ClassName + ': ' + Exception(Obj).Message
  else if Assigned(Obj) then
    Result := Obj.ClassName
  else
    Result := '(nil)';
end;

function MontarRastro(Endereco: CodePointer; QuantidadeFrames: Longint; Frames: PCodePointer): string;
var
  I: integer;
begin
  // sem informação de linha (-gl) o rastro traz somente endereços
  Result := LineEnding + 'Rastro:' + LineEnding + BackTraceStrFunc(Endereco);
  for I := 0 to QuantidadeFrames - 1 do
    Result := Result + LineEnding + BackTraceStrFunc(Frames[I]);
end;

function RastroExcecaoAtual(E: TObject): string;
begin
  // ExceptAddr/ExceptFrames só descrevem E enquanto ela é a exceção sendo tratada (bloco except)
  if ExceptObject = E then
    Result := MontarRastro(ExceptAddr, ExceptFrameCount, ExceptFrames)
  else
    Result := '';
end;

procedure ExcecaoLevantada(Obj: TObject; Endereco: CodePointer; QuantidadeFrames: Longint;
  Frames: PCodePointer);
begin
  // chamado pela RTL a cada raise, inclusive de exceções tratadas pelo ACBr/Zeos
  if (ModoAtual = mlDebug) and not Registrando then
    Registrar(nlDebug, ORIGEM_EXCECAO, 'Levantada ' + DescreverObjeto(Obj),
      MontarRastro(Endereco, QuantidadeFrames, Frames), False);
  if Assigned(RaiseProcAnterior) then
    RaiseProcAnterior(Obj, Endereco, QuantidadeFrames, Frames);
end;

procedure RegistrarAmbiente;
var
  Parametros: string;
  I: integer;
begin
  Parametros := '';
  for I := 1 to ParamCount do
    Parametros := Parametros + ' ' + ParamStr(I);
  LogDebug(ORIGEM_APLICACAO, 'Ambiente:' + LineEnding +
    'Executável: ' + ParamStr(0) + LineEnding +
    'Parâmetros:' + Parametros + LineEnding +
    'Plataforma: ' + {$I %FPCTARGETOS%} + '-' + {$I %FPCTARGETCPU%} + LineEnding +
    'FPC: ' + {$I %FPCVERSION%} + LineEnding +
    'Compilado em: ' + {$I %DATE%} + ' ' + {$I %TIME%} + LineEnding +
    'PID: ' + IntToStr(GetProcessID) + LineEnding +
    'Pasta atual: ' + GetCurrentDir + LineEnding +
    'Pasta de logs: ' + PastaAtual);
end;

procedure IniciarLog(const Pasta: string; Modo: TModoLog);
begin
  EnterCriticalSection(SecaoLog);
  try
    if Pasta = '' then
      PastaAtual := PastaLogsPadrao
    else
      PastaAtual := IncludeTrailingPathDelimiter(Pasta);
    ModoAtual := Modo;
  finally
    LeaveCriticalSection(SecaoLog);
  end;
end;

procedure DefinirModoLog(Modo: TModoLog);
var
  Anterior: TModoLog;
begin
  // --verbose/--debug na linha de comando prevalecem sobre um modo menos detalhado configurado
  if ModoParametro > Modo then
    Modo := ModoParametro;
  Anterior := ModoAtual;
  ModoAtual := Modo;
  if Modo <> Anterior then
    LogInfo(ORIGEM_APLICACAO, 'Modo de log: ' + NOMES_MODO[Modo]);
  if (Modo = mlDebug) and (Anterior <> mlDebug) then
    RegistrarAmbiente;
end;

procedure LimparLogsAntigos(DiasRetencao: integer);
var
  Busca: TSearchRec;
  Limite: TDateTime;
begin
  Limite := Date - DiasRetencao;
  if FindFirst(PastaAtual + NomeAplicacao + '-*.log', faAnyFile, Busca) = 0 then
  try
    repeat
      if ((Busca.Attr and faDirectory) = 0) and (FileDateToDateTime(Busca.Time) < Limite) then
        DeleteFile(PastaAtual + Busca.Name);
    until FindNext(Busca) <> 0;
  finally
    FindClose(Busca);
  end;
end;

function LerModoLogIni(Ini: TCustomIniFile): TModoLog;
var
  Valor: integer;
begin
  Valor := Ini.ReadInteger(LOG_SECAO_INI, LOG_CHAVE_MODO, Ord(mlNormal));
  if (Valor < Ord(Low(TModoLog))) or (Valor > Ord(High(TModoLog))) then
    Result := mlNormal
  else
    Result := TModoLog(Valor);
end;

procedure GravarModoLogIni(Ini: TCustomIniFile; Modo: TModoLog);
begin
  Ini.WriteInteger(LOG_SECAO_INI, LOG_CHAVE_MODO, Ord(Modo));
end;

procedure LogErro(const Origem, Mensagem: string);
begin
  Registrar(nlErro, Origem, Mensagem, '', False);
end;

procedure LogAviso(const Origem, Mensagem: string);
begin
  Registrar(nlAviso, Origem, Mensagem, '', False);
end;

procedure LogInfo(const Origem, Mensagem: string);
begin
  Registrar(nlInfo, Origem, Mensagem, '', False);
end;

procedure LogVerboso(const Origem, Mensagem: string);
begin
  if LogAtivo(nlVerboso) then
    Registrar(nlVerboso, Origem, Mensagem, '', False);
end;

procedure LogDebug(const Origem, Mensagem: string);
begin
  if LogAtivo(nlDebug) then
    Registrar(nlDebug, Origem, Mensagem, '', False);
end;

procedure LogExcecao(E: Exception; const Origem: string; const Contexto: string);
var
  Mensagem, Rastro: string;
begin
  Mensagem := DescreverObjeto(E);
  if Contexto <> '' then
    Mensagem := Contexto + ': ' + Mensagem;
  Rastro := '';
  if ModoAtual = mlDebug then
    Rastro := RastroExcecaoAtual(E);
  Registrar(nlErro, Origem, Mensagem, Rastro, False);
end;

{ TTratadorExcecoes }

procedure TTratadorExcecoes.TratarExcecao(Sender: TObject; E: Exception);
var
  Mensagem: string;
begin
  Mensagem := 'Exceção não tratada ' + DescreverObjeto(E);
  if Sender is TComponent then
    Mensagem := Mensagem + LineEnding + 'Sender: ' + Sender.ClassName + ' ' + TComponent(Sender).Name;
  // exceção não tratada é falha do aplicativo: o rastro vai também para o log principal
  Registrar(nlErro, ORIGEM_APLICACAO, Mensagem, RastroExcecaoAtual(E), True);
  // com um handler registrado o LCL deixa de exibir o diálogo padrão
  Application.ShowException(E);
end;

initialization
  InitCriticalSection(SecaoLog);
  PastaAtual := PastaLogsPadrao;
  ModoParametro := ModoLogLinhaComando;
  ModoAtual := ModoParametro;
  LimparLogsAntigos(LOG_DIAS_RETENCAO);
  LogInfo(ORIGEM_APLICACAO, 'Sessão iniciada: ' + ParamStr(0) + ' (PID ' + IntToStr(GetProcessID) +
    '), modo de log ' + NOMES_MODO[ModoAtual]);
  if ModoAtual = mlDebug then
    RegistrarAmbiente;
  RaiseProcAnterior := RaiseProc;
  RaiseProc := @ExcecaoLevantada;
  Tratador := TTratadorExcecoes.Create;
  Application.AddOnExceptionHandler(@Tratador.TratarExcecao);

finalization
  LogInfo(ORIGEM_APLICACAO, 'Sessão encerrada');
  if Assigned(Application) then
    Application.RemoveOnExceptionHandler(@Tratador.TratarExcecao);
  Tratador.Free;
  RaiseProc := RaiseProcAnterior;
  DoneCriticalSection(SecaoLog);

end.
