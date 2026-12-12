unit usaenfce;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, ACBrNFe, ACBrNFe.RetObterDFe;

type

  TProgressoSAENFCe = procedure(Atual, Total: integer) of object;

  { TSAENFCe }

  // SAE NFC-e da SEFAZ-SP: listagem de chaves (NFCeListagemChaves) e download de XML (NFCeDownloadXML)
  TSAENFCe = class(TComponent)
  private
    FACBrNFe: TACBrNFe;
    FLog: TStringList;
    FOnProgresso: TProgressoSAENFCe;
    function GetLog: TStrings;
    procedure SetACBrNFe(AValue: TACBrNFe);
    procedure ValidarConfiguracao;
    procedure ValidarChave(const Chave: string);
    procedure GravarArquivo(const Arquivo, XML: string);
    function NomeArquivoEvento(const Chave, Id: string; Indice: integer): string;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    function ConsultarListagem(DataInicial, DataFinal: TDateTime): TRetObterDFe; virtual;
    function ConsultarDownload(const Chave: string): TRetObterDFe; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function ListarChaves(DataInicial, DataFinal: TDateTime; Chaves: TStrings): integer;
    function BaixarXML(const Chave, Pasta: string): string;
    function Baixar(Chaves: TStrings; const Pasta: string): integer;
    property Log: TStrings read GetLog;
    property OnProgresso: TProgressoSAENFCe read FOnProgresso write FOnProgresso;
  published
    property ACBrNFe: TACBrNFe read FACBrNFe write SetACBrNFe;
  end;

const
  SAE_UF = 'SP';
  SAE_DIAS_MAXIMO = 100;
  SAE_MODELO_NFCE = '65';

implementation

uses
  StrUtils, ulog;

const
  TAMANHO_CHAVE = 44;
  NAMESPACE_NFE = 'http://www.portalfiscal.inf.br/nfe';
  DECLARACAO_XML = '<?xml version="1.0" encoding="UTF-8"?>';
  SUFIXO_NFE = '-nfe.xml';
  SUFIXO_EVENTO = '-procEventoNFe.xml';
  MSG_SEM_ACBRNFE = 'Componente ACBrNFe não atribuído ao SAE NFC-e';
  MSG_UF_INVALIDA = 'O SAE NFC-e (listagem e download de XML) está disponível somente para a UF %s. ' +
    'UF configurada: %s';
  MSG_PERIODO_INVALIDO = 'A data inicial deve ser anterior à data final';
  MSG_PERIODO_EXCEDIDO = 'O período da consulta não pode exceder %d dias';
  MSG_CHAVE_INVALIDA = 'Chave de acesso inválida: %s';
  MSG_CHAVE_NAO_NFCE = 'A chave %s não é de uma NFC-e (modelo 65)';
  MSG_SEM_XML = 'A SEFAZ não retornou o XML da NFC-e %s (%d - %s)';
  MSG_SEM_AVANCO = 'A listagem retornou incompleta sem avançar a data da última NFC-e (%s); ' +
    'consulta interrompida';
  MSG_ERRO_DOWNLOAD = '%s: %s';
  ORIGEM_LOG = 'SAENFCe';

function IncluirNamespace(const XML: string): string;
var
  P, F: integer;
begin
  // o nfeProc/procEventoNFe vem recortado do retorno e herda o namespace do elemento pai,
  // que não acompanha o recorte; sem ele o arquivo não é reconhecido como NFe
  Result := XML;
  F := Pos('>', Result);
  if (F = 0) or (Pos('xmlns', Copy(Result, 1, F)) > 0) then
    Exit;
  P := 2;
  while (P < F) and not (Result[P] in [' ', '>', '/', #9, #10, #13]) do
    Inc(P);
  Insert(' xmlns="' + NAMESPACE_NFE + '"', Result, P);
end;

{ TSAENFCe }

constructor TSAENFCe.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FLog := TStringList.Create;
end;

destructor TSAENFCe.Destroy;
begin
  FLog.Free;
  inherited Destroy;
end;

function TSAENFCe.GetLog: TStrings;
begin
  Result := FLog;
end;

procedure TSAENFCe.SetACBrNFe(AValue: TACBrNFe);
begin
  if FACBrNFe = AValue then
    Exit;
  if Assigned(FACBrNFe) then
    FACBrNFe.RemoveFreeNotification(Self);
  FACBrNFe := AValue;
  if Assigned(FACBrNFe) then
    FACBrNFe.FreeNotification(Self);
end;

procedure TSAENFCe.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FACBrNFe) then
    FACBrNFe := nil;
end;

procedure TSAENFCe.ValidarConfiguracao;
var
  UF: string;
begin
  if not Assigned(FACBrNFe) then
    raise Exception.Create(MSG_SEM_ACBRNFE);
  UF := UpperCase(FACBrNFe.Configuracoes.WebServices.UF);
  if UF <> SAE_UF then
    raise Exception.CreateFmt(MSG_UF_INVALIDA, [SAE_UF, UF]);
end;

procedure TSAENFCe.ValidarChave(const Chave: string);
var
  C: char;
begin
  if Length(Chave) <> TAMANHO_CHAVE then
    raise Exception.CreateFmt(MSG_CHAVE_INVALIDA, [Chave]);
  for C in Chave do
    if not (C in ['0'..'9']) then
      raise Exception.CreateFmt(MSG_CHAVE_INVALIDA, [Chave]);
  // modelo nas posições 21-22 da chave
  if Copy(Chave, 21, 2) <> SAE_MODELO_NFCE then
    raise Exception.CreateFmt(MSG_CHAVE_NAO_NFCE, [Chave]);
end;

function TSAENFCe.ConsultarListagem(DataInicial, DataFinal: TDateTime): TRetObterDFe;
begin
  // cStat fora de 100/101/107/200 gera exceção com o xMotivo da SEFAZ
  FACBrNFe.ObterListaChaves(DataInicial, DataFinal);
  Result := FACBrNFe.WebServices.ObterDFe.retObterDFe;
end;

function TSAENFCe.ConsultarDownload(const Chave: string): TRetObterDFe;
begin
  FACBrNFe.ObterDownloadXml(Chave);
  Result := FACBrNFe.WebServices.ObterDFe.retObterDFe;
end;

function TSAENFCe.ListarChaves(DataInicial, DataFinal: TDateTime; Chaves: TStrings): integer;
var
  Lista: TStringList;
  Retorno: TRetObterDFe;
  Inicio: TDateTime;
begin
  ValidarConfiguracao;
  if DataInicial >= DataFinal then
    raise Exception.Create(MSG_PERIODO_INVALIDO);
  if DataFinal - DataInicial > SAE_DIAS_MAXIMO then
    raise Exception.CreateFmt(MSG_PERIODO_EXCEDIDO, [SAE_DIAS_MAXIMO]);

  LogVerboso(ORIGEM_LOG, 'Listagem de chaves de ' + DateTimeToStr(DataInicial) + ' a ' + DateTimeToStr(DataFinal));
  // a nova consulta parte do minuto da última NFC-e e repete as chaves desse minuto
  Lista := TStringList.Create;
  try
    Lista.Sorted := True;
    Lista.Duplicates := dupIgnore;
    Inicio := DataInicial;
    repeat
      Retorno := ConsultarListagem(Inicio, DataFinal);
      LogDebug(ORIGEM_LOG, Format('Consulta a partir de %s: cStat %d, %d chave(s), incompleta: %s',
        [DateTimeToStr(Inicio), Retorno.cStat, Retorno.chNFCe.Count, BoolToStr(Retorno.ListaIncompleta, True)]));
      Lista.AddStrings(Retorno.chNFCe);
      // cStat 101: lista cortada no limite de chaves por consulta
      if not Retorno.ListaIncompleta then
        Break;
      if Retorno.dhEmisUltNfce <= Inicio then
        raise Exception.CreateFmt(MSG_SEM_AVANCO, [DateTimeToStr(Retorno.dhEmisUltNfce)]);
      Inicio := Retorno.dhEmisUltNfce;
    until False;
    Chaves.Assign(Lista);
    Result := Lista.Count;
    LogInfo(ORIGEM_LOG, Format('Listagem concluída: %d chave(s)', [Result]));
  finally
    Lista.Free;
  end;
end;

procedure TSAENFCe.GravarArquivo(const Arquivo, XML: string);
var
  Fluxo: TFileStream;
  Conteudo: string;
begin
  Conteudo := IncluirNamespace(XML);
  if not StartsText('<?xml', Conteudo) then
    Conteudo := DECLARACAO_XML + Conteudo;
  Fluxo := TFileStream.Create(Arquivo, fmCreate);
  try
    Fluxo.WriteBuffer(Conteudo[1], Length(Conteudo));
  finally
    Fluxo.Free;
  end;
end;

function TSAENFCe.NomeArquivoEvento(const Chave, Id: string; Indice: integer): string;
begin
  if Id <> '' then
    Result := Id + SUFIXO_EVENTO
  else
    Result := Chave + '-' + IntToStr(Indice + 1) + SUFIXO_EVENTO;
end;

function TSAENFCe.BaixarXML(const Chave, Pasta: string): string;
var
  Retorno: TRetObterDFe;
  Caminho: string;
  I: integer;
begin
  ValidarConfiguracao;
  ValidarChave(Chave);
  LogDebug(ORIGEM_LOG, 'Download da NFC-e ' + Chave);
  Retorno := ConsultarDownload(Chave);
  if Retorno.nfeProc.XML = '' then
    raise Exception.CreateFmt(MSG_SEM_XML, [Chave, Retorno.cStat, Retorno.xMotivo]);

  Caminho := IncludeTrailingPathDelimiter(Pasta);
  ForceDirectories(Caminho);
  Result := Caminho + Chave + SUFIXO_NFE;
  GravarArquivo(Result, Retorno.nfeProc.XML);
  // eventos (ex.: cancelamento) acompanham a nota; a importação os ignora
  for I := 0 to Retorno.procEventoNFe.Count - 1 do
    GravarArquivo(Caminho + NomeArquivoEvento(Chave, Retorno.procEventoNFe[I].Id, I),
      Retorno.procEventoNFe[I].XML);
  LogDebug(ORIGEM_LOG, Format('XML gravado em %s com %d evento(s)', [Result, Retorno.procEventoNFe.Count]));
end;

function TSAENFCe.Baixar(Chaves: TStrings; const Pasta: string): integer;
var
  I: integer;
begin
  // erro de configuração interrompe antes de repetir a mesma falha em cada chave
  ValidarConfiguracao;
  FLog.Clear;
  Result := 0;
  LogVerboso(ORIGEM_LOG, Format('Download de %d NFC-e(s) para %s', [Chaves.Count, Pasta]));
  for I := 0 to Chaves.Count - 1 do
  begin
    if Assigned(FOnProgresso) then
      FOnProgresso(I + 1, Chaves.Count);
    try
      BaixarXML(Chaves[I], Pasta);
      Inc(Result);
    except
      on E: Exception do
      begin
        LogExcecao(E, ORIGEM_LOG, 'Download da NFC-e ' + Chaves[I]);
        FLog.Add(Format(MSG_ERRO_DOWNLOAD, [Chaves[I], E.Message]));
      end;
    end;
  end;
  LogInfo(ORIGEM_LOG, Format('Download concluído: %d de %d NFC-e(s)', [Result, Chaves.Count]));
end;

end.
