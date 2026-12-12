unit tstfrmsaenfce;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testregistry, ZConnection, ZDataset, ACBrNFe,
  ufrmsaenfce;

type

  { TTesteFrmSAENFCe }

  TTesteFrmSAENFCe = class(TTestCase)
  private
    FPasta: string;
    FConexao: TZConnection;
    FACBrNFe: TACBrNFe;
    FForm: TfrmSAENFCe;
    FChaves: TStringList;
    procedure GravarNotaNoBanco(const Chave: string);
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestPeriodoPadrao;
    procedure TestPastaPadraoDosDownloads;
    procedure TestGridMarcaSomenteNotasNovas;
    procedure TestMarcarEDesmarcarTodas;
    procedure TestFecharCancelaForm;
  end;

implementation

uses
  Forms, Controls, FileUtil, udmdnfe;

const
  CHAVE_IMPORTADA = '35261212345678000195650010000111291000000011';
  CHAVE_NOVA = '35261212345678000195650020000000071000000022';

{ TTesteFrmSAENFCe }

procedure TTesteFrmSAENFCe.SetUp;
var
  I: integer;
begin
  // o executor de testes não inicializa o widgetset, necessário para criar forms
  if not (AppInitialized in Application.Flags) then
    Application.Initialize;

  FPasta := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'nfestudio-teste-frmsae-' +
    IntToStr(GetProcessID) + PathDelim;
  DeleteDirectory(FPasta, False);
  ForceDirectories(FPasta);

  FConexao := TZConnection.Create(nil);
  FConexao.Protocol := 'sqlite';
  FConexao.Database := FPasta + 'teste.sqlite3';
  FConexao.Connect;

  // o datamodule aponta para frmMain.ZConnection1, que não existe no teste
  dmdNFe := TdmdNFe.Create(nil);
  for I := 0 to dmdNFe.ComponentCount - 1 do
    if dmdNFe.Components[I] is TZQuery then
      TZQuery(dmdNFe.Components[I]).Connection := FConexao;
  dmdNFe.sqlCreateTables.Connection := FConexao;
  dmdNFe.CriarTabelas;

  FACBrNFe := TACBrNFe.Create(nil);
  FACBrNFe.Configuracoes.Arquivos.DownloadDFe.PathDownload := FPasta + 'Downloads';
  FForm := TfrmSAENFCe.Create(nil);
  FForm.Iniciar(FACBrNFe);
  FChaves := TStringList.Create;
end;

procedure TTesteFrmSAENFCe.TearDown;
begin
  FChaves.Free;
  FForm.Free;
  FACBrNFe.Free;
  FreeAndNil(dmdNFe);
  FConexao.Free;
  DeleteDirectory(FPasta, False);
end;

procedure TTesteFrmSAENFCe.GravarNotaNoBanco(const Chave: string);
var
  I: integer;
begin
  // somente o necessário para dmdNFe.ObterXMLNFe encontrar a nota
  for I := 0 to dmdNFe.cmdInsNFeCab.Params.Count - 1 do
    dmdNFe.cmdInsNFeCab.Params[I].Clear;
  dmdNFe.cmdInsNFeCab.ParamByName('CHNFE').AsString := Chave;
  dmdNFe.cmdInsNFeCab.ParamByName('XML').AsString := '<nfeProc/>';
  dmdNFe.cmdInsNFeCab.ExecSQL;
end;

procedure TTesteFrmSAENFCe.TestPeriodoPadrao;
begin
  AssertEquals('desde o início de ontem', Date - 1, FForm.dtpDataInicial.DateTime);
  AssertTrue('até agora', FForm.dtpDataFinal.DateTime > FForm.dtpDataInicial.DateTime);
  AssertTrue('não futura', FForm.dtpDataFinal.DateTime <= Now);
end;

procedure TTesteFrmSAENFCe.TestPastaPadraoDosDownloads;
begin
  AssertEquals(FPasta + 'Downloads' + PathDelim + 'NFCe', FForm.edtPasta.Directory);
  AssertTrue('importa por padrão', FForm.chkImportar.Checked);
end;

procedure TTesteFrmSAENFCe.TestGridMarcaSomenteNotasNovas;
begin
  GravarNotaNoBanco(CHAVE_IMPORTADA);
  FChaves.CommaText := CHAVE_IMPORTADA + ',' + CHAVE_NOVA;
  FForm.PreencherGrid(FChaves);

  AssertEquals('linhas', 3, FForm.grdChaves.RowCount);
  AssertEquals('chave', CHAVE_IMPORTADA, FForm.grdChaves.Cells[1, 1]);
  AssertEquals('série', '1', FForm.grdChaves.Cells[2, 1]);
  AssertEquals('número', '11129', FForm.grdChaves.Cells[3, 1]);
  AssertEquals('importada', 'Importada', FForm.grdChaves.Cells[4, 1]);
  AssertEquals('importada desmarcada', '0', FForm.grdChaves.Cells[0, 1]);
  AssertEquals('série', '2', FForm.grdChaves.Cells[2, 2]);
  AssertEquals('número', '7', FForm.grdChaves.Cells[3, 2]);
  AssertEquals('nova', 'Nova', FForm.grdChaves.Cells[4, 2]);
  AssertEquals('nova marcada', '1', FForm.grdChaves.Cells[0, 2]);
  AssertEquals('resumo', '2 chave(s) listada(s), 1 ainda não importada(s)', FForm.lblResumo.Caption);

  FForm.ObterChavesMarcadas(FChaves);
  AssertEquals('somente a nova', CHAVE_NOVA, FChaves.CommaText);
end;

procedure TTesteFrmSAENFCe.TestMarcarEDesmarcarTodas;
begin
  GravarNotaNoBanco(CHAVE_IMPORTADA);
  FChaves.CommaText := CHAVE_IMPORTADA + ',' + CHAVE_NOVA;
  FForm.PreencherGrid(FChaves);

  FForm.btnMarcarTodas.Click;
  FForm.ObterChavesMarcadas(FChaves);
  AssertEquals('todas marcadas', 2, FChaves.Count);

  FForm.btnDesmarcarTodas.Click;
  FForm.ObterChavesMarcadas(FChaves);
  AssertEquals('nenhuma marcada', 0, FChaves.Count);
end;

procedure TTesteFrmSAENFCe.TestFecharCancelaForm;
begin
  AssertTrue('Esc fecha', FForm.btnFechar.Cancel);
  AssertEquals('ModalResult', Ord(mrCancel), Ord(FForm.btnFechar.ModalResult));
  AssertEquals('baixar não fecha sozinho', Ord(mrNone), Ord(FForm.btnBaixar.ModalResult));
end;

initialization
  RegisterTest(TTesteFrmSAENFCe);

end.
