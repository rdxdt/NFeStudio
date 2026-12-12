unit ufrmsaenfce;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  ComCtrls, Grids, EditBtn, DateTimePicker, ACBrNFe, usaenfce;

type

  { TfrmSAENFCe }

  TfrmSAENFCe = class(TForm)
    pnlFiltro: TPanel;
    lblDataInicial: TLabel;
    dtpDataInicial: TDateTimePicker;
    lblDataFinal: TLabel;
    dtpDataFinal: TDateTimePicker;
    btnListar: TButton;
    lblResumo: TLabel;
    grdChaves: TStringGrid;
    pnlDownload: TPanel;
    lblPasta: TLabel;
    edtPasta: TDirectoryEdit;
    chkImportar: TCheckBox;
    pnlBotoes: TPanel;
    btnMarcarTodas: TButton;
    btnDesmarcarTodas: TButton;
    pgbProgresso: TProgressBar;
    btnBaixar: TButton;
    btnFechar: TButton;
    procedure FormCreate(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure btnListarClick(Sender: TObject);
    procedure btnBaixarClick(Sender: TObject);
    procedure btnMarcarTodasClick(Sender: TObject);
    procedure btnDesmarcarTodasClick(Sender: TObject);
  private
    FSAENFCe: TSAENFCe;
    FProcessando: Boolean;
    FPastaImportar: string;
    procedure MarcarTodas(Marcar: Boolean);
    procedure AtualizarProgresso(Atual, Total: integer);
    procedure DefinirProcessando(Valor: Boolean);
    function ResumoLog: string;
  public
    procedure Iniciar(ACBrNFe: TACBrNFe);
    procedure PreencherGrid(Chaves: TStrings);
    procedure ObterChavesMarcadas(Chaves: TStrings);
    class function Exibir(ACBrNFe: TACBrNFe; out PastaImportar: string): Boolean;
  end;

var
  frmSAENFCe: TfrmSAENFCe;

implementation

uses
  StrUtils, udmdnfe, ulog;

{$R *.lfm}

const
  ORIGEM_LOG = 'frmSAENFCe';
  COL_MARCAR = 0;
  COL_CHAVE = 1;
  COL_SERIE = 2;
  COL_NUMERO = 3;
  COL_SITUACAO = 4;
  // devem ser iguais a ValueChecked/ValueUnchecked da coluna de seleção no lfm
  VALOR_MARCADO = '1';
  VALOR_DESMARCADO = '0';
  SITUACAO_IMPORTADA = 'Importada';
  SITUACAO_NOVA = 'Nova';
  SUBPASTA_NFCE = 'NFCe';
  FORMATO_SUBPASTA = 'yyyymmdd"-"hhnnss';
  MAXIMO_LINHAS_LOG = 10;
  MSG_RESUMO = '%d chave(s) listada(s), %d ainda não importada(s)';
  MSG_PROGRESSO = 'Baixando %d de %d';
  MSG_NENHUMA_MARCADA = 'Marque ao menos uma chave para baixar';
  MSG_SEM_PASTA = 'Informe a pasta onde os XMLs serão gravados';
  MSG_BAIXADOS = '%d de %d XML(s) baixado(s) em:'#10'%s';
  MSG_FALHAS = #10#10'Falhas:'#10'%s';
  MSG_MAIS_FALHAS = '... e mais %d';
  MSG_PROCESSANDO = 'Aguarde o término do download';

{ TfrmSAENFCe }

class function TfrmSAENFCe.Exibir(ACBrNFe: TACBrNFe; out PastaImportar: string): Boolean;
begin
  PastaImportar := '';
  frmSAENFCe := TfrmSAENFCe.Create(Application);
  try
    frmSAENFCe.Iniciar(ACBrNFe);
    Result := frmSAENFCe.ShowModal = mrOK;
    if Result then
      PastaImportar := frmSAENFCe.FPastaImportar;
  finally
    FreeAndNil(frmSAENFCe);
  end;
end;

procedure TfrmSAENFCe.FormCreate(Sender: TObject);
begin
  FSAENFCe := TSAENFCe.Create(Self);
  FSAENFCe.OnProgresso := @AtualizarProgresso;
  dtpDataInicial.DateTime := Date - 1;
  dtpDataFinal.DateTime := Now;
end;

procedure TfrmSAENFCe.Iniciar(ACBrNFe: TACBrNFe);
var
  PastaDownload: string;
begin
  FSAENFCe.ACBrNFe := ACBrNFe;
  PastaDownload := ACBrNFe.Configuracoes.Arquivos.DownloadDFe.PathDownload;
  if PastaDownload <> '' then
    edtPasta.Directory := IncludeTrailingPathDelimiter(PastaDownload) + SUBPASTA_NFCE;
end;

procedure TfrmSAENFCe.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  // o download chama ProcessMessages; fechar o form no meio liberaria o FSAENFCe em uso
  CanClose := not FProcessando;
  if not CanClose then
    MessageDlg(MSG_PROCESSANDO, mtWarning, [mbOK], 0);
end;

procedure TfrmSAENFCe.DefinirProcessando(Valor: Boolean);
begin
  FProcessando := Valor;
  pnlFiltro.Enabled := not Valor;
  grdChaves.Enabled := not Valor;
  pnlDownload.Enabled := not Valor;
  btnMarcarTodas.Enabled := not Valor;
  btnDesmarcarTodas.Enabled := not Valor;
  btnBaixar.Enabled := not Valor;
  btnFechar.Enabled := not Valor;
  if Valor then
    Screen.Cursor := crHourGlass
  else
    Screen.Cursor := crDefault;
end;

procedure TfrmSAENFCe.btnListarClick(Sender: TObject);
var
  Chaves: TStringList;
begin
  Chaves := TStringList.Create;
  try
    try
      DefinirProcessando(True);
      try
        FSAENFCe.ListarChaves(dtpDataInicial.DateTime, dtpDataFinal.DateTime, Chaves);
      finally
        DefinirProcessando(False);
      end;
      PreencherGrid(Chaves);
    except
      on E: Exception do
      begin
        LogExcecao(E, ORIGEM_LOG, 'Listagem de chaves');
        MessageDlg(E.Message, mtError, [mbOK], 0);
      end;
    end;
  finally
    Chaves.Free;
  end;
end;

procedure TfrmSAENFCe.PreencherGrid(Chaves: TStrings);
var
  I, Linha, Novas: integer;
  Chave: string;
  Importada: Boolean;
begin
  Novas := 0;
  grdChaves.RowCount := grdChaves.FixedRows + Chaves.Count;
  for I := 0 to Chaves.Count - 1 do
  begin
    Linha := grdChaves.FixedRows + I;
    Chave := Chaves[I];
    Importada := dmdNFe.ObterXMLNFe(Chave) <> '';
    if not Importada then
      Inc(Novas);
    grdChaves.Cells[COL_MARCAR, Linha] := IfThen(Importada, VALOR_DESMARCADO, VALOR_MARCADO);
    grdChaves.Cells[COL_CHAVE, Linha] := Chave;
    // série nas posições 23-25 e número nas posições 26-34 da chave
    grdChaves.Cells[COL_SERIE, Linha] := IntToStr(StrToIntDef(Copy(Chave, 23, 3), 0));
    grdChaves.Cells[COL_NUMERO, Linha] := IntToStr(StrToIntDef(Copy(Chave, 26, 9), 0));
    grdChaves.Cells[COL_SITUACAO, Linha] := IfThen(Importada, SITUACAO_IMPORTADA, SITUACAO_NOVA);
  end;
  lblResumo.Caption := Format(MSG_RESUMO, [Chaves.Count, Novas]);
  pgbProgresso.Position := 0;
end;

procedure TfrmSAENFCe.ObterChavesMarcadas(Chaves: TStrings);
var
  Linha: integer;
begin
  Chaves.Clear;
  for Linha := grdChaves.FixedRows to grdChaves.RowCount - 1 do
    if grdChaves.Cells[COL_MARCAR, Linha] = VALOR_MARCADO then
      Chaves.Add(grdChaves.Cells[COL_CHAVE, Linha]);
end;

procedure TfrmSAENFCe.MarcarTodas(Marcar: Boolean);
var
  Linha: integer;
begin
  for Linha := grdChaves.FixedRows to grdChaves.RowCount - 1 do
    grdChaves.Cells[COL_MARCAR, Linha] := IfThen(Marcar, VALOR_MARCADO, VALOR_DESMARCADO);
end;

procedure TfrmSAENFCe.btnMarcarTodasClick(Sender: TObject);
begin
  MarcarTodas(True);
end;

procedure TfrmSAENFCe.btnDesmarcarTodasClick(Sender: TObject);
begin
  MarcarTodas(False);
end;

procedure TfrmSAENFCe.AtualizarProgresso(Atual, Total: integer);
begin
  pgbProgresso.Max := Total;
  pgbProgresso.Position := Atual;
  lblResumo.Caption := Format(MSG_PROGRESSO, [Atual, Total]);
  Application.ProcessMessages;
end;

function TfrmSAENFCe.ResumoLog: string;
var
  I: integer;
begin
  Result := '';
  for I := 0 to FSAENFCe.Log.Count - 1 do
  begin
    if I = MAXIMO_LINHAS_LOG then
    begin
      Result := Result + Format(MSG_MAIS_FALHAS, [FSAENFCe.Log.Count - I]);
      Break;
    end;
    Result := Result + FSAENFCe.Log[I] + LineEnding;
  end;
end;

procedure TfrmSAENFCe.btnBaixarClick(Sender: TObject);
var
  Chaves: TStringList;
  Pasta, Mensagem: string;
  Quantidade: integer;
begin
  Chaves := TStringList.Create;
  try
    ObterChavesMarcadas(Chaves);
    if Chaves.Count = 0 then
    begin
      MessageDlg(MSG_NENHUMA_MARCADA, mtWarning, [mbOK], 0);
      Exit;
    end;
    if Trim(edtPasta.Directory) = '' then
    begin
      MessageDlg(MSG_SEM_PASTA, mtWarning, [mbOK], 0);
      Exit;
    end;
    // subpasta por lote: a importação percorre a pasta inteira e deve pegar só as notas deste download
    Pasta := IncludeTrailingPathDelimiter(edtPasta.Directory) + FormatDateTime(FORMATO_SUBPASTA, Now);
    try
      DefinirProcessando(True);
      try
        Quantidade := FSAENFCe.Baixar(Chaves, Pasta);
      finally
        DefinirProcessando(False);
      end;
    except
      on E: Exception do
      begin
        LogExcecao(E, ORIGEM_LOG, 'Download de XML');
        MessageDlg(E.Message, mtError, [mbOK], 0);
        Exit;
      end;
    end;

    Mensagem := Format(MSG_BAIXADOS, [Quantidade, Chaves.Count, Pasta]);
    if FSAENFCe.Log.Count > 0 then
      MessageDlg(Mensagem + Format(MSG_FALHAS, [ResumoLog]), mtWarning, [mbOK], 0)
    else
      MessageDlg(Mensagem, mtInformation, [mbOK], 0);

    if (Quantidade > 0) and chkImportar.Checked then
    begin
      FPastaImportar := Pasta;
      ModalResult := mrOK;
    end;
  finally
    Chaves.Free;
  end;
end;

end.
