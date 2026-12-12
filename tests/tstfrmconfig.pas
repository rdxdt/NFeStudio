unit tstfrmconfig;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testregistry, IniFiles, ufrmconfig;

type

  { TfrmConfigTeste }

  // expõe a leitura/gravação da seção Emitente sem abrir o form em modal
  TfrmConfigTeste = class(TfrmConfig)
  public
    procedure Carregar(Ini: TCustomIniFile);
    procedure Salvar(Ini: TCustomIniFile);
    procedure CarregarConsulta(Ini: TCustomIniFile);
    procedure SalvarConsulta(Ini: TCustomIniFile);
    procedure CarregarModoLog(Ini: TCustomIniFile);
    procedure SalvarModoLog(Ini: TCustomIniFile);
  end;

  { TTesteFrmConfig }

  TTesteFrmConfig = class(TTestCase)
  private
    FForm: TfrmConfigTeste;
    FIni: TMemIniFile;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestCarregarEmitente;
    procedure TestSalvarEmitente;
    procedure TestEmitenteVazio;
    procedure TestCNPJAlfanumerico;
    procedure TestConsultaCNPJPadrao;
    procedure TestConsultaCNPJSalvarECarregar;
    procedure TestConsultaCNPJSenhaComChave;
    procedure TestSSLXmlSignLibItens;
    procedure TestSSLCryptLibItens;
    procedure TestLogCarregarESalvar;
  end;

implementation

uses
  Forms, synacode, ACBrUtil.FilesIO, ACBrDFeSSL, ulog;

const
  SECAO = 'Emitente';
  SECAO_CONSULTA = 'ConsultaCNPJ';

{ TfrmConfigTeste }

procedure TfrmConfigTeste.Carregar(Ini: TCustomIniFile);
begin
  CarregarEmitente(Ini);
end;

procedure TfrmConfigTeste.Salvar(Ini: TCustomIniFile);
begin
  SalvarEmitente(Ini);
end;

procedure TfrmConfigTeste.CarregarConsulta(Ini: TCustomIniFile);
begin
  CarregarConsultaCNPJ(Ini);
end;

procedure TfrmConfigTeste.SalvarConsulta(Ini: TCustomIniFile);
begin
  SalvarConsultaCNPJ(Ini);
end;

procedure TfrmConfigTeste.CarregarModoLog(Ini: TCustomIniFile);
begin
  CarregarLog(Ini);
end;

procedure TfrmConfigTeste.SalvarModoLog(Ini: TCustomIniFile);
begin
  SalvarLog(Ini);
end;

{ TTesteFrmConfig }

procedure TTesteFrmConfig.SetUp;
begin
  // o executor de testes não inicializa o widgetset, necessário para criar forms
  if not (AppInitialized in Application.Flags) then
    Application.Initialize;
  FForm := TfrmConfigTeste.Create(nil);
  FIni := TMemIniFile.Create('');
end;

procedure TTesteFrmConfig.TearDown;
begin
  FIni.Free;
  FForm.Free;
end;

procedure TTesteFrmConfig.TestCarregarEmitente;
begin
  FIni.WriteString(SECAO, 'CNPJCPF', '12345678000195');
  FIni.WriteString(SECAO, 'IE', '123456789110');
  FIni.WriteString(SECAO, 'RazaoSocial', 'Empresa Teste Ltda');
  FIni.WriteString(SECAO, 'Fantasia', 'Teste');
  FIni.WriteInteger(SECAO, 'CRT', 1);
  FIni.WriteString(SECAO, 'Fone', '1133334444');
  FIni.WriteString(SECAO, 'CEP', '01310100');
  FIni.WriteString(SECAO, 'Logradouro', 'Av. Paulista');
  FIni.WriteString(SECAO, 'Numero', '1000');
  FIni.WriteString(SECAO, 'Complemento', 'Sala 1');
  FIni.WriteString(SECAO, 'Bairro', 'Bela Vista');
  FIni.WriteInteger(SECAO, 'CodMunicipio', 3550308);
  FIni.WriteString(SECAO, 'Municipio', 'São Paulo');
  FIni.WriteString(SECAO, 'UF', 'SP');

  FForm.Carregar(FIni);
  AssertEquals('CNPJ formatado', '12.345.678/0001-95', FForm.edtEmitCNPJCPF.Text);
  AssertEquals('IE', '123456789110', FForm.edtEmitIE.Text);
  AssertEquals('razão social', 'Empresa Teste Ltda', FForm.edtEmitRazaoSocial.Text);
  AssertEquals('fantasia', 'Teste', FForm.edtEmitFantasia.Text);
  AssertEquals('CRT 1 = primeiro item', 0, FForm.cbxEmitCRT.ItemIndex);
  AssertEquals('fone', '1133334444', FForm.edtEmitFone.Text);
  AssertEquals('CEP formatado', '01310-100', FForm.edtEmitCEP.Text);
  AssertEquals('logradouro', 'Av. Paulista', FForm.edtEmitLogradouro.Text);
  AssertEquals('número', '1000', FForm.edtEmitNumero.Text);
  AssertEquals('complemento', 'Sala 1', FForm.edtEmitComplemento.Text);
  AssertEquals('bairro', 'Bela Vista', FForm.edtEmitBairro.Text);
  AssertEquals('cód. município', 3550308, FForm.speEmitCodMunicipio.Value);
  AssertEquals('município', 'São Paulo', FForm.edtEmitMunicipio.Text);
  AssertEquals('UF', 'SP', FForm.cbxEmitUF.Text);
end;

procedure TTesteFrmConfig.TestSalvarEmitente;
begin
  FForm.edtEmitCNPJCPF.Text := '123.456.789-09';
  FForm.edtEmitIE.Text := ' ISENTO ';
  FForm.edtEmitRazaoSocial.Text := 'Produtor Rural';
  FForm.cbxEmitCRT.ItemIndex := 2;
  FForm.edtEmitFone.Text := '(11) 3333-4444';
  FForm.edtEmitCEP.Text := '01310-100';
  FForm.speEmitCodMunicipio.Value := 3550308;
  FForm.cbxEmitUF.ItemIndex := FForm.cbxEmitUF.Items.IndexOf('RJ');

  FForm.Salvar(FIni);
  AssertEquals('CPF sem máscara', '12345678909', FIni.ReadString(SECAO, 'CNPJCPF', ''));
  AssertEquals('IE sem espaços', 'ISENTO', FIni.ReadString(SECAO, 'IE', ''));
  AssertEquals('razão social', 'Produtor Rural', FIni.ReadString(SECAO, 'RazaoSocial', ''));
  AssertEquals('CRT código NF-e', '3', FIni.ReadString(SECAO, 'CRT', ''));
  AssertEquals('fone só dígitos', '1133334444', FIni.ReadString(SECAO, 'Fone', ''));
  AssertEquals('CEP só dígitos', '01310100', FIni.ReadString(SECAO, 'CEP', ''));
  AssertEquals('cód. município', 3550308, FIni.ReadInteger(SECAO, 'CodMunicipio', 0));
  AssertEquals('UF', 'RJ', FIni.ReadString(SECAO, 'UF', ''));
end;

procedure TTesteFrmConfig.TestEmitenteVazio;
begin
  FForm.Carregar(FIni);
  AssertEquals('CNPJ', '', FForm.edtEmitCNPJCPF.Text);
  // FormatarCEP('') do ACBr devolveria '00000-000'
  AssertEquals('CEP', '', FForm.edtEmitCEP.Text);
  AssertEquals('CRT sem seleção', -1, FForm.cbxEmitCRT.ItemIndex);
  AssertEquals('UF sem seleção', -1, FForm.cbxEmitUF.ItemIndex);

  FForm.Salvar(FIni);
  AssertEquals('CRT vazio', '', FIni.ReadString(SECAO, 'CRT', 'x'));
  AssertEquals('CEP vazio', '', FIni.ReadString(SECAO, 'CEP', 'x'));
  AssertEquals('UF vazia', '', FIni.ReadString(SECAO, 'UF', 'x'));
end;

procedure TTesteFrmConfig.TestCNPJAlfanumerico;
begin
  FForm.edtEmitCNPJCPF.Text := '12.abc.345/01de-35';
  FForm.Salvar(FIni);
  AssertEquals('letras preservadas', '12ABC34501DE35', FIni.ReadString(SECAO, 'CNPJCPF', ''));
  FForm.Carregar(FIni);
  AssertEquals('formatado', '12.ABC.345/01DE-35', FForm.edtEmitCNPJCPF.Text);
end;

procedure TTesteFrmConfig.TestConsultaCNPJPadrao;
begin
  FForm.CarregarConsulta(FIni);
  AssertEquals('provedor CNPJ.ws', 3, FForm.cbxConsultaCNPJProvedor.ItemIndex);
  AssertEquals('defasagem', 999, FForm.speConsultaCNPJDefasagemMaximo.Value);
  AssertTrue('pesquisar IBGE', FForm.chkConsultaCNPJPesquisarIBGE.Checked);
  AssertEquals('senha', '', FForm.edtConsultaCNPJSenha.Text);
end;

procedure TTesteFrmConfig.TestConsultaCNPJSalvarECarregar;
begin
  FForm.cbxConsultaCNPJProvedor.ItemIndex := 2;
  FForm.edtConsultaCNPJUsuario.Text := ' usuario ';
  FForm.edtConsultaCNPJSenha.Text := 'token-secreto';
  FForm.speConsultaCNPJDefasagemMaximo.Value := 30;
  FForm.edtConsultaCNPJIniServicos.Text := '/tmp/servicos.ini';
  FForm.chkConsultaCNPJPesquisarIBGE.Checked := False;

  FForm.SalvarConsulta(FIni);
  AssertEquals('provedor', 2, FIni.ReadInteger(SECAO_CONSULTA, 'Provedor', -1));
  AssertEquals('usuário sem espaços', 'usuario', FIni.ReadString(SECAO_CONSULTA, 'Usuario', ''));
  AssertEquals('senha em Base64 (sem ChaveCryptINI)', EncodeBase64('token-secreto'),
    FIni.ReadString(SECAO_CONSULTA, 'Senha', ''));
  AssertEquals('proxy não é gravado na seção', '', FIni.ReadString(SECAO_CONSULTA, 'ProxyHost', ''));

  FForm.cbxConsultaCNPJProvedor.ItemIndex := 0;
  FForm.edtConsultaCNPJSenha.Text := '';
  FForm.CarregarConsulta(FIni);
  AssertEquals('provedor', 2, FForm.cbxConsultaCNPJProvedor.ItemIndex);
  AssertEquals('senha', 'token-secreto', FForm.edtConsultaCNPJSenha.Text);
  AssertEquals('defasagem', 30, FForm.speConsultaCNPJDefasagemMaximo.Value);
  AssertEquals('arquivo de serviços', '/tmp/servicos.ini', FForm.edtConsultaCNPJIniServicos.Text);
  AssertFalse('pesquisar IBGE', FForm.chkConsultaCNPJPesquisarIBGE.Checked);
end;

procedure TTesteFrmConfig.TestConsultaCNPJSenhaComChave;
const
  CHAVE = 'chave-teste';
begin
  FForm.ACBrNFe1.Configuracoes.ChaveCryptINI := CHAVE;
  FForm.edtConsultaCNPJSenha.Text := 'token-secreto';
  FForm.SalvarConsulta(FIni);
  AssertEquals('senha cifrada como a do certificado', EncodeBase64(StrCrypt('token-secreto', CHAVE)),
    FIni.ReadString(SECAO_CONSULTA, 'Senha', ''));
  FForm.edtConsultaCNPJSenha.Text := '';
  FForm.CarregarConsulta(FIni);
  AssertEquals('senha decifrada', 'token-secreto', FForm.edtConsultaCNPJSenha.Text);
end;

procedure TTesteFrmConfig.TestSSLXmlSignLibItens;
begin
  // ItemIndex = Ord(valor): sem o item LibXml2 o Linux não tinha biblioteca de validação/assinatura
  AssertEquals('um item por valor do enum', Ord(High(TSSLXmlSignLib)) + 1,
    FForm.cbxSSLXmlSignLib.Items.Count);
  AssertEquals('LibXml2', 'LibXml2', FForm.cbxSSLXmlSignLib.Items[Ord(xsLibXml2)]);
end;

procedure TTesteFrmConfig.TestSSLCryptLibItens;
begin
  // CNGCrypt só é oferecido no Windows, onde existe a API CNG
  {$IFDEF MSWINDOWS}
  AssertEquals('um item por valor do enum', Ord(High(TSSLCryptLib)) + 1,
    FForm.cbxSSLCryptLib.Items.Count);
  AssertEquals('CNGCrypt', 'CNGCrypt', FForm.cbxSSLCryptLib.Items[Ord(cryCNGCrypt)]);
  {$ELSE}
  AssertEquals('sem CNGCrypt', Ord(cryCNGCrypt), FForm.cbxSSLCryptLib.Items.Count);
  {$ENDIF}
end;

procedure TTesteFrmConfig.TestLogCarregarESalvar;
begin
  FForm.CarregarModoLog(FIni);
  AssertEquals('padrão normal', Ord(mlNormal), FForm.cbxModoLog.ItemIndex);
  AssertEquals('pasta exibida', PastaLogs, FForm.edtPastaLog.Text);
  AssertEquals('um item por modo', Ord(High(TModoLog)) + 1, FForm.cbxModoLog.Items.Count);

  FForm.cbxModoLog.ItemIndex := Ord(mlDebug);
  FForm.SalvarModoLog(FIni);
  AssertEquals('gravado', Ord(mlDebug), FIni.ReadInteger(LOG_SECAO_INI, LOG_CHAVE_MODO, -1));
  FForm.cbxModoLog.ItemIndex := 0;
  FForm.CarregarModoLog(FIni);
  AssertEquals('lido', Ord(mlDebug), FForm.cbxModoLog.ItemIndex);

  FForm.cbxModoLog.ItemIndex := -1;
  FForm.SalvarModoLog(FIni);
  AssertEquals('sem seleção grava normal', Ord(mlNormal), FIni.ReadInteger(LOG_SECAO_INI, LOG_CHAVE_MODO, -1));
end;

initialization
  RegisterTest(TTesteFrmConfig);

end.
