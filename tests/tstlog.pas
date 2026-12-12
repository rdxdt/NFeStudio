unit tstlog;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testregistry, IniFiles, ulog;

type

  { TTesteLog }

  TTesteLog = class(TTestCase)
  private
    FPasta: string;
    FPastaAnterior: string;
    FModoAnterior: TModoLog;
    function LerArquivo(const Arquivo: string): string;
    procedure GravarTodosNiveis;
    procedure CriarArquivo(const Nome: string; Data: TDateTime);
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestPastaPadrao;
    procedure TestModoNormal;
    procedure TestModoVerboso;
    procedure TestModoDebug;
    procedure TestLogAtivo;
    procedure TestExcecao;
    procedure TestExcecaoDebugComRastro;
    procedure TestExcecaoLevantadaSomenteNoDebug;
    procedure TestMensagemMultilinha;
    procedure TestModoIni;
    procedure TestLimparLogsAntigos;
    procedure TestFalhaDeGravacaoNaoInterrompe;
  end;

implementation

uses
  FileUtil;

{ TTesteLog }

procedure TTesteLog.SetUp;
begin
  FPastaAnterior := PastaLogs;
  FModoAnterior := ModoLog;
  FPasta := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'nfestudio-teste-log-' +
    IntToStr(GetProcessID) + PathDelim;
  DeleteDirectory(FPasta, False);
  IniciarLog(FPasta, mlNormal);
end;

procedure TTesteLog.TearDown;
begin
  IniciarLog(FPastaAnterior, FModoAnterior);
  DeleteDirectory(FPasta, False);
end;

function TTesteLog.LerArquivo(const Arquivo: string): string;
var
  Linhas: TStringList;
begin
  Result := '';
  if not FileExists(Arquivo) then
    Exit;
  Linhas := TStringList.Create;
  try
    Linhas.LoadFromFile(Arquivo);
    Result := Linhas.Text;
  finally
    Linhas.Free;
  end;
end;

procedure TTesteLog.GravarTodosNiveis;
begin
  LogErro('Teste', 'mensagem de erro');
  LogAviso('Teste', 'mensagem de aviso');
  LogInfo('Teste', 'mensagem de info');
  LogVerboso('Teste', 'mensagem verbosa');
  LogDebug('Teste', 'mensagem de debug');
end;

procedure TTesteLog.CriarArquivo(const Nome: string; Data: TDateTime);
var
  Linhas: TStringList;
begin
  ForceDirectories(FPasta);
  Linhas := TStringList.Create;
  try
    Linhas.Add('x');
    Linhas.SaveToFile(FPasta + Nome);
  finally
    Linhas.Free;
  end;
  FileSetDate(FPasta + Nome, DateTimeToFileDate(Data));
end;

procedure TTesteLog.TestPastaPadrao;
var
  Pasta: string;
begin
  Pasta := PastaLogsPadrao;
  AssertTrue('termina com separador', Pasta[Length(Pasta)] = PathDelim);
  AssertTrue('nome do executável na pasta', Pos(PathDelim + 'nfestudiotests' + PathDelim, Pasta) > 0);
  {$IFDEF MSWINDOWS}
  AssertTrue('pasta Logs', Pos(PathDelim + 'Logs' + PathDelim, Pasta) > 0);
  {$ELSE}
  {$IFNDEF DARWIN}
  if GetEnvironmentVariable('XDG_STATE_HOME') = '' then
    AssertEquals('XDG state padrão', IncludeTrailingPathDelimiter(GetUserDir) + '.local/state/nfestudiotests/logs/',
      Pasta);
  {$ENDIF}
  {$ENDIF}
  AssertEquals('arquivo principal', FPasta + 'nfestudiotests-' + FormatDateTime('yyyy"-"mm"-"dd', Date) + '.log',
    ArquivoLog);
  AssertEquals('arquivo de debug', FPasta + 'nfestudiotests-debug-' + FormatDateTime('yyyy"-"mm"-"dd', Date) +
    '.log', ArquivoLogDebug);
end;

procedure TTesteLog.TestModoNormal;
var
  Texto: string;
begin
  GravarTodosNiveis;
  Texto := LerArquivo(ArquivoLog);
  AssertTrue('erro', Pos('ERRO    [Teste] mensagem de erro', Texto) > 0);
  AssertTrue('aviso', Pos('AVISO   [Teste] mensagem de aviso', Texto) > 0);
  AssertTrue('info', Pos('INFO    [Teste] mensagem de info', Texto) > 0);
  AssertEquals('sem verboso', 0, Pos('mensagem verbosa', Texto));
  AssertEquals('sem debug', 0, Pos('mensagem de debug', Texto));
  AssertFalse('sem arquivo de debug', FileExists(ArquivoLogDebug));
end;

procedure TTesteLog.TestModoVerboso;
var
  Texto: string;
begin
  IniciarLog(FPasta, mlVerboso);
  GravarTodosNiveis;
  Texto := LerArquivo(ArquivoLog);
  AssertTrue('erro', Pos('mensagem de erro', Texto) > 0);
  AssertTrue('verboso', Pos('VERBOSO [Teste] mensagem verbosa', Texto) > 0);
  AssertEquals('sem debug', 0, Pos('mensagem de debug', Texto));
  AssertFalse('sem arquivo de debug', FileExists(ArquivoLogDebug));
end;

procedure TTesteLog.TestModoDebug;
var
  Texto, Debug: string;
begin
  IniciarLog(FPasta, mlDebug);
  GravarTodosNiveis;
  Texto := LerArquivo(ArquivoLog);
  Debug := LerArquivo(ArquivoLogDebug);
  AssertTrue('principal com verboso', Pos('mensagem verbosa', Texto) > 0);
  AssertEquals('principal sem debug', 0, Pos('mensagem de debug', Texto));
  AssertTrue('debug com erro', Pos('mensagem de erro', Debug) > 0);
  AssertTrue('debug com verboso', Pos('mensagem verbosa', Debug) > 0);
  AssertTrue('debug com debug', Pos('DEBUG   [T', Debug) > 0);
  AssertTrue('debug com a mensagem', Pos('[Teste] mensagem de debug', Debug) > 0);
end;

procedure TTesteLog.TestLogAtivo;
begin
  AssertTrue('normal: info', LogAtivo(nlInfo));
  AssertFalse('normal: verboso', LogAtivo(nlVerboso));
  IniciarLog(FPasta, mlVerboso);
  AssertTrue('verboso: verboso', LogAtivo(nlVerboso));
  AssertFalse('verboso: debug', LogAtivo(nlDebug));
  IniciarLog(FPasta, mlDebug);
  AssertTrue('debug: debug', LogAtivo(nlDebug));
end;

procedure TTesteLog.TestExcecao;
var
  Texto: string;
begin
  try
    raise EConvertError.Create('valor inválido');
  except
    on E: Exception do
      LogExcecao(E, 'Teste', 'Conversão do campo');
  end;
  Texto := LerArquivo(ArquivoLog);
  AssertTrue('classe, mensagem e contexto',
    Pos('ERRO    [Teste] Conversão do campo: EConvertError: valor inválido', Texto) > 0);
  AssertEquals('rastro só no debug', 0, Pos('Rastro:', Texto));
end;

procedure TTesteLog.TestExcecaoDebugComRastro;
var
  Debug: string;
begin
  IniciarLog(FPasta, mlDebug);
  try
    raise EConvertError.Create('valor inválido');
  except
    on E: Exception do
      LogExcecao(E, 'Teste');
  end;
  Debug := LerArquivo(ArquivoLogDebug);
  AssertTrue('exceção', Pos('[Teste] EConvertError: valor inválido', Debug) > 0);
  AssertTrue('rastro', Pos('Rastro:', Debug) > 0);
  AssertEquals('principal sem rastro', 0, Pos('Rastro:', LerArquivo(ArquivoLog)));
end;

procedure TTesteLog.TestExcecaoLevantadaSomenteNoDebug;
begin
  // exceção tratada sem LogExcecao, como as internas do ACBr/Zeos
  try
    raise EConvertError.Create('silenciosa normal');
  except
  end;
  AssertEquals('normal não registra', 0, Pos('silenciosa normal', LerArquivo(ArquivoLog)));

  IniciarLog(FPasta, mlDebug);
  try
    raise EConvertError.Create('silenciosa debug');
  except
  end;
  AssertTrue('debug registra a exceção levantada',
    Pos('[Exceção] Levantada EConvertError: silenciosa debug', LerArquivo(ArquivoLogDebug)) > 0);
  AssertEquals('não vai ao principal', 0, Pos('silenciosa debug', LerArquivo(ArquivoLog)));
end;

procedure TTesteLog.TestMensagemMultilinha;
var
  Linhas: TStringList;
begin
  LogInfo('Teste', 'primeira' + #13#10 + 'segunda' + #10 + 'terceira');
  Linhas := TStringList.Create;
  try
    Linhas.LoadFromFile(ArquivoLog);
    AssertEquals('três linhas', 3, Linhas.Count);
    AssertTrue('primeira com cabeçalho', Pos('[Teste] primeira', Linhas[0]) > 0);
    AssertEquals('continuação recuada', '    segunda', Linhas[1]);
    AssertEquals('continuação recuada', '    terceira', Linhas[2]);
  finally
    Linhas.Free;
  end;
end;

procedure TTesteLog.TestModoIni;
var
  Ini: TMemIniFile;
begin
  Ini := TMemIniFile.Create('');
  try
    AssertTrue('ausente: normal', LerModoLogIni(Ini) = mlNormal);
    GravarModoLogIni(Ini, mlDebug);
    AssertEquals('gravado como inteiro', 2, Ini.ReadInteger(LOG_SECAO_INI, LOG_CHAVE_MODO, -1));
    AssertTrue('lido', LerModoLogIni(Ini) = mlDebug);
    Ini.WriteInteger(LOG_SECAO_INI, LOG_CHAVE_MODO, 99);
    AssertTrue('inválido: normal', LerModoLogIni(Ini) = mlNormal);
  finally
    Ini.Free;
  end;
end;

procedure TTesteLog.TestLimparLogsAntigos;
begin
  CriarArquivo('nfestudiotests-2000-01-01.log', Now - 40);
  CriarArquivo('nfestudiotests-recente.log', Now - 5);
  CriarArquivo('outro-programa.log', Now - 40);
  LimparLogsAntigos(30);
  AssertFalse('antigo removido', FileExists(FPasta + 'nfestudiotests-2000-01-01.log'));
  AssertTrue('recente mantido', FileExists(FPasta + 'nfestudiotests-recente.log'));
  AssertTrue('de outro programa mantido', FileExists(FPasta + 'outro-programa.log'));
end;

procedure TTesteLog.TestFalhaDeGravacaoNaoInterrompe;
var
  Arquivo: string;
begin
  // a "pasta" de logs é um arquivo: não é possível criar o log dentro dela
  CriarArquivo('bloqueio', Now);
  Arquivo := FPasta + 'bloqueio';
  IniciarLog(Arquivo, mlDebug);
  LogErro('Teste', 'não deve levantar exceção');
  AssertFalse('nada gravado', FileExists(ArquivoLog));
end;

initialization
  RegisterTest(TTesteLog);

end.
