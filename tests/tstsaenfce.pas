unit tstsaenfce;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testregistry, ACBrNFe, ACBrNFe.RetObterDFe, usaenfce;

type

  TPaginaListagem = record
    Chaves: string;
    cStat: integer;
    dhEmisUltNfce: TDateTime;
  end;

  { TSAENFCeMock }

  // substitui os webservices NFCeListagemChaves e NFCeDownloadXML da SEFAZ-SP
  TSAENFCeMock = class(TSAENFCe)
  private
    FRetorno: TRetObterDFe;
    FPaginas: array of TPaginaListagem;
    FInicios: array of TDateTime;
    FFinais: array of TDateTime;
    FChavesBaixadas: TStringList;
    FXMLNFe: string;
    FIdEvento: string;
    FXMLEvento: string;
    function GetListagens: integer;
  protected
    function ConsultarListagem(DataInicial, DataFinal: TDateTime): TRetObterDFe; override;
    function ConsultarDownload(const Chave: string): TRetObterDFe; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure AdicionarPagina(const Chaves: string; cStat: integer; dhEmisUltNfce: TDateTime);
    property Listagens: integer read GetListagens;
    property ChavesBaixadas: TStringList read FChavesBaixadas;
    property XMLNFe: string read FXMLNFe write FXMLNFe;
    property IdEvento: string read FIdEvento write FIdEvento;
    property XMLEvento: string read FXMLEvento write FXMLEvento;
  end;

  { TTesteSAENFCe }

  TTesteSAENFCe = class(TTestCase)
  private
    FPasta: string;
    FACBrNFe: TACBrNFe;
    FSAE: TSAENFCeMock;
    FChaves: TStringList;
    FProgressos: TStringList;
    procedure RegistrarProgresso(Atual, Total: integer);
    function LerArquivo(const Arquivo: string): string;
    function XMLRecortado: string;
    procedure ListarPeriodoPadrao;
    procedure ListarPeriodoExcedido;
    procedure ListarPeriodoInvertido;
    procedure BaixarChaveModelo55;
    procedure BaixarChaveCurta;
    procedure BaixarSemXML;
    procedure BaixarLote;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestListarChavesPaginaUnica;
    procedure TestListarChavesPaginacao;
    procedure TestListarChavesSemAvancoGeraExcecao;
    procedure TestListarChavesUFNaoSP;
    procedure TestListarChavesPeriodoInvalido;
    procedure TestBaixarXMLGravaNotaEEventos;
    procedure TestBaixarXMLChaveInvalida;
    procedure TestBaixarXMLSemRetorno;
    procedure TestBaixarRegistraFalhasNoLog;
    procedure TestBaixarUFNaoSP;
    procedure TestSemACBrNFeGeraExcecao;
  end;

implementation

uses
  DateUtils, FileUtil, StrUtils;

const
  CHAVE_A = '35261212345678000195650010000000011000000011';
  CHAVE_B = '35261212345678000195650010000000021000000022';
  CHAVE_C = '35261212345678000195650010000000031000000033';
  CHAVE_D = '35261212345678000195650010000000041000000044';
  // NF-e modelo 55 da fixture, recusada pelo SAE NFC-e
  CHAVE_PROCNFE = '35150905481336000137550010000111291000111298';
  ARQUIVO_PROCNFE = CHAVE_PROCNFE + '-nfe.xml';
  ID_EVENTO = 'ID1101113526121234567800019565001000000001100000001101';
  NAMESPACE_NFE = 'xmlns="http://www.portalfiscal.inf.br/nfe"';

function PastaFixtures: string;
begin
  // o executável é gerado em bin/linux64/tests e as fixtures ficam em tests/fixtures
  Result := ExpandFileName(ExtractFilePath(ParamStr(0)) + '../../../tests/fixtures') + PathDelim;
end;

{ TSAENFCeMock }

constructor TSAENFCeMock.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FRetorno := TRetObterDFe.Create;
  FChavesBaixadas := TStringList.Create;
end;

destructor TSAENFCeMock.Destroy;
begin
  FRetorno.Free;
  FChavesBaixadas.Free;
  inherited Destroy;
end;

function TSAENFCeMock.GetListagens: integer;
begin
  Result := Length(FInicios);
end;

procedure TSAENFCeMock.AdicionarPagina(const Chaves: string; cStat: integer; dhEmisUltNfce: TDateTime);
begin
  SetLength(FPaginas, Length(FPaginas) + 1);
  FPaginas[High(FPaginas)].Chaves := Chaves;
  FPaginas[High(FPaginas)].cStat := cStat;
  FPaginas[High(FPaginas)].dhEmisUltNfce := dhEmisUltNfce;
end;

function TSAENFCeMock.ConsultarListagem(DataInicial, DataFinal: TDateTime): TRetObterDFe;
var
  Pagina: TPaginaListagem;
begin
  SetLength(FInicios, Length(FInicios) + 1);
  FInicios[High(FInicios)] := DataInicial;
  SetLength(FFinais, Length(FFinais) + 1);
  FFinais[High(FFinais)] := DataFinal;
  // evita laço infinito no teste caso a paginação não pare
  if High(FInicios) > High(FPaginas) then
    raise Exception.Create('consulta além das páginas do mock');

  Pagina := FPaginas[High(FInicios)];
  FRetorno.Clear;
  FRetorno.cStat := Pagina.cStat;
  FRetorno.dhEmisUltNfce := Pagina.dhEmisUltNfce;
  FRetorno.chNFCe.CommaText := Pagina.Chaves;
  Result := FRetorno;
end;

function TSAENFCeMock.ConsultarDownload(const Chave: string): TRetObterDFe;
begin
  FChavesBaixadas.Add(Chave);
  FRetorno.Clear;
  if FXMLNFe = '' then
  begin
    FRetorno.cStat := 217;
    FRetorno.xMotivo := 'NFC-e não consta na base de dados da SEFAZ';
    Exit(FRetorno);
  end;
  FRetorno.cStat := 200;
  FRetorno.nfeProc.XML := FXMLNFe;
  if FXMLEvento <> '' then
    with FRetorno.procEventoNFe.New do
    begin
      Id := FIdEvento;
      XML := FXMLEvento;
    end;
  Result := FRetorno;
end;

{ TTesteSAENFCe }

procedure TTesteSAENFCe.SetUp;
begin
  FPasta := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'nfestudio-teste-sae-' +
    IntToStr(GetProcessID) + PathDelim;
  DeleteDirectory(FPasta, False);
  ForceDirectories(FPasta);

  FACBrNFe := TACBrNFe.Create(nil);
  FACBrNFe.Configuracoes.WebServices.UF := 'SP';
  FSAE := TSAENFCeMock.Create(nil);
  FSAE.ACBrNFe := FACBrNFe;
  FChaves := TStringList.Create;
  FProgressos := TStringList.Create;
end;

procedure TTesteSAENFCe.TearDown;
begin
  FProgressos.Free;
  FChaves.Free;
  FSAE.Free;
  FACBrNFe.Free;
  DeleteDirectory(FPasta, False);
end;

procedure TTesteSAENFCe.RegistrarProgresso(Atual, Total: integer);
begin
  FProgressos.Add(Format('%d/%d', [Atual, Total]));
end;

function TTesteSAENFCe.LerArquivo(const Arquivo: string): string;
var
  Lista: TStringList;
begin
  Lista := TStringList.Create;
  try
    Lista.LoadFromFile(Arquivo);
    Result := Lista.Text;
  finally
    Lista.Free;
  end;
end;

function TTesteSAENFCe.XMLRecortado: string;
begin
  // simula o nfeProc recortado do retorno da SEFAZ: sem declaração e sem o namespace do nfeProc
  Result := Trim(LerArquivo(PastaFixtures + ARQUIVO_PROCNFE));
  Delete(Result, 1, Pos('?>', Result) + 1);
  Result := StringReplace(Result, '<nfeProc versao="3.10" ' + NAMESPACE_NFE + '>',
    '<nfeProc versao="3.10">', []);
end;

procedure TTesteSAENFCe.ListarPeriodoPadrao;
begin
  FSAE.ListarChaves(EncodeDateTime(2026, 12, 1, 0, 0, 0, 0), EncodeDateTime(2026, 12, 2, 0, 0, 0, 0), FChaves);
end;

procedure TTesteSAENFCe.ListarPeriodoExcedido;
begin
  FSAE.ListarChaves(EncodeDate(2026, 1, 1), EncodeDate(2026, 1, 1) + SAE_DIAS_MAXIMO + 1, FChaves);
end;

procedure TTesteSAENFCe.ListarPeriodoInvertido;
begin
  FSAE.ListarChaves(EncodeDate(2026, 1, 2), EncodeDate(2026, 1, 1), FChaves);
end;

procedure TTesteSAENFCe.BaixarChaveModelo55;
begin
  FSAE.BaixarXML(CHAVE_PROCNFE, FPasta);
end;

procedure TTesteSAENFCe.BaixarChaveCurta;
begin
  FSAE.BaixarXML('3526121234', FPasta);
end;

procedure TTesteSAENFCe.BaixarSemXML;
begin
  FSAE.BaixarXML(CHAVE_A, FPasta);
end;

procedure TTesteSAENFCe.BaixarLote;
begin
  FSAE.Baixar(FChaves, FPasta);
end;

procedure TTesteSAENFCe.TestListarChavesPaginaUnica;
begin
  FSAE.AdicionarPagina(CHAVE_B + ',' + CHAVE_A, 100, 0);
  AssertEquals('quantidade', 2, FSAE.ListarChaves(EncodeDate(2026, 12, 1), EncodeDate(2026, 12, 2), FChaves));
  AssertEquals('uma consulta', 1, FSAE.Listagens);
  AssertEquals('ordenadas pela chave', CHAVE_A, FChaves[0]);
  AssertEquals(CHAVE_B, FChaves[1]);
  AssertEquals('data inicial', EncodeDate(2026, 12, 1), FSAE.FInicios[0]);
  AssertEquals('data final', EncodeDate(2026, 12, 2), FSAE.FFinais[0]);
end;

procedure TTesteSAENFCe.TestListarChavesPaginacao;
var
  UltimaEmissao: TDateTime;
begin
  UltimaEmissao := EncodeDateTime(2026, 12, 1, 15, 30, 0, 0);
  // cStat 101: lista incompleta; a próxima página repete a chave do minuto da última NFC-e
  FSAE.AdicionarPagina(CHAVE_A + ',' + CHAVE_B + ',' + CHAVE_C, 101, UltimaEmissao);
  FSAE.AdicionarPagina(CHAVE_C + ',' + CHAVE_D, 100, 0);
  AssertEquals('sem chaves repetidas', 4,
    FSAE.ListarChaves(EncodeDate(2026, 12, 1), EncodeDate(2026, 12, 2), FChaves));
  AssertEquals('duas consultas', 2, FSAE.Listagens);
  AssertEquals('segunda parte da última emissão', UltimaEmissao, FSAE.FInicios[1]);
  AssertEquals('mesma data final', EncodeDate(2026, 12, 2), FSAE.FFinais[1]);
  AssertEquals(CHAVE_D, FChaves[3]);
end;

procedure TTesteSAENFCe.TestListarChavesSemAvancoGeraExcecao;
begin
  FSAE.AdicionarPagina(CHAVE_A, 101, EncodeDateTime(2026, 12, 1, 0, 0, 0, 0));
  AssertException(Exception, @ListarPeriodoPadrao);
  AssertEquals('não repete a consulta', 1, FSAE.Listagens);
end;

procedure TTesteSAENFCe.TestListarChavesUFNaoSP;
begin
  FACBrNFe.Configuracoes.WebServices.UF := 'MG';
  FSAE.AdicionarPagina(CHAVE_A, 100, 0);
  AssertException(Exception, @ListarPeriodoPadrao);
  AssertEquals('não consulta a SEFAZ', 0, FSAE.Listagens);
end;

procedure TTesteSAENFCe.TestListarChavesPeriodoInvalido;
begin
  FSAE.AdicionarPagina(CHAVE_A, 100, 0);
  AssertException('acima de 100 dias', Exception, @ListarPeriodoExcedido);
  AssertException('data final anterior', Exception, @ListarPeriodoInvertido);
  AssertEquals('não consulta a SEFAZ', 0, FSAE.Listagens);
end;

procedure TTesteSAENFCe.TestBaixarXMLGravaNotaEEventos;
var
  Arquivo, Conteudo, ArquivoEvento: string;
begin
  FSAE.XMLNFe := XMLRecortado;
  FSAE.IdEvento := ID_EVENTO;
  FSAE.XMLEvento := '<procEventoNFe versao="1.00"><evento versao="1.00"/></procEventoNFe>';

  Arquivo := FSAE.BaixarXML(CHAVE_A, FPasta + 'lote');
  AssertEquals('nome do arquivo', FPasta + 'lote' + PathDelim + CHAVE_A + '-nfe.xml', Arquivo);
  AssertTrue('nota gravada', FileExists(Arquivo));
  Conteudo := LerArquivo(Arquivo);
  AssertTrue('declaração XML', StartsText('<?xml', Conteudo));
  AssertTrue('namespace no nfeProc', Pos('<nfeProc ' + NAMESPACE_NFE, Conteudo) > 0);

  ArquivoEvento := FPasta + 'lote' + PathDelim + ID_EVENTO + '-procEventoNFe.xml';
  AssertTrue('evento gravado', FileExists(ArquivoEvento));
  AssertTrue('namespace no evento', Pos('<procEventoNFe ' + NAMESPACE_NFE, LerArquivo(ArquivoEvento)) > 0);

  // o arquivo gravado deve ser lido como NFe pelo ACBr, como na importação
  FACBrNFe.NotasFiscais.LoadFromFile(Arquivo);
  AssertEquals('NFe lida', 1, FACBrNFe.NotasFiscais.Count);
  AssertEquals('protocolo', '135150003833609', FACBrNFe.NotasFiscais[0].NFe.procNFe.nProt);
end;

procedure TTesteSAENFCe.TestBaixarXMLChaveInvalida;
begin
  FSAE.XMLNFe := XMLRecortado;
  AssertException('modelo 55', Exception, @BaixarChaveModelo55);
  AssertException('chave curta', Exception, @BaixarChaveCurta);
  AssertEquals('não consulta a SEFAZ', 0, FSAE.ChavesBaixadas.Count);
end;

procedure TTesteSAENFCe.TestBaixarXMLSemRetorno;
begin
  AssertException(Exception, @BaixarSemXML);
  AssertFalse('nenhum arquivo gravado', FileExists(FPasta + CHAVE_A + '-nfe.xml'));
end;

procedure TTesteSAENFCe.TestBaixarRegistraFalhasNoLog;
begin
  FSAE.XMLNFe := XMLRecortado;
  FSAE.OnProgresso := @RegistrarProgresso;
  FChaves.CommaText := CHAVE_A + ',' + CHAVE_PROCNFE + ',' + CHAVE_B;
  AssertEquals('baixadas', 2, FSAE.Baixar(FChaves, FPasta));
  AssertEquals('uma falha', 1, FSAE.Log.Count);
  AssertTrue('falha identifica a chave', StartsStr(CHAVE_PROCNFE, FSAE.Log[0]));
  AssertEquals('progresso', '1/3,2/3,3/3', FProgressos.CommaText);
  AssertTrue(FileExists(FPasta + CHAVE_A + '-nfe.xml'));
  AssertTrue(FileExists(FPasta + CHAVE_B + '-nfe.xml'));
end;

procedure TTesteSAENFCe.TestBaixarUFNaoSP;
begin
  FACBrNFe.Configuracoes.WebServices.UF := 'RJ';
  FSAE.XMLNFe := XMLRecortado;
  FChaves.Add(CHAVE_A);
  AssertException(Exception, @BaixarLote);
  AssertEquals('não consulta a SEFAZ', 0, FSAE.ChavesBaixadas.Count);
end;

procedure TTesteSAENFCe.TestSemACBrNFeGeraExcecao;
begin
  FSAE.ACBrNFe := nil;
  FSAE.AdicionarPagina(CHAVE_A, 100, 0);
  AssertException(Exception, @ListarPeriodoPadrao);
  // o vínculo é desfeito quando o ACBrNFe é destruído
  FSAE.ACBrNFe := FACBrNFe;
  FreeAndNil(FACBrNFe);
  AssertNull('vínculo desfeito', FSAE.ACBrNFe);
  FACBrNFe := TACBrNFe.Create(nil);
end;

initialization
  RegisterTest(TTesteSAENFCe);

end.
