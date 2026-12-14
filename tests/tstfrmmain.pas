unit tstfrmmain;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testregistry, ACBrNFe;

type

  { TTesteFrmMain }

  // o form não é criado: o FormCreate grava o INI do usuário e conecta ao banco
  TTesteFrmMain = class(TTestCase)
  private
    FACBrNFe: TACBrNFe;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestAbrirPFXLegado;
  end;

implementation

uses
  ACBrDFeSSL, OpenSSLExt, ufrmmain;

const
  // autoassinado, com CNPJ fictício e cifras antigas (RC2-40/3DES), como os PFX que dependem do provider legacy
  ARQ_PFX = 'certificado-teste-legado.pfx';
  SENHA_PFX = '1234';
  CNPJ_PFX = '11222333000181';

function PastaFixtures: string;
begin
  // o executável é gerado em bin/linux64/tests e as fixtures ficam em tests/fixtures
  Result := ExpandFileName(ExtractFilePath(ParamStr(0)) + '../../../tests/fixtures') + PathDelim;
end;

{ TTesteFrmMain }

procedure TTesteFrmMain.SetUp;
begin
  FACBrNFe := TACBrNFe.Create(nil);
end;

procedure TTesteFrmMain.TearDown;
begin
  FreeAndNil(FACBrNFe);
end;

procedure TTesteFrmMain.TestAbrirPFXLegado;
begin
  if not InitSSLInterface then
    Ignore('OpenSSL não instalado');
  TfrmMain.CarregarProviderPadraoOpenSSL;
  FACBrNFe.Configuracoes.Geral.SSLCryptLib := cryOpenSSL;
  FACBrNFe.Configuracoes.Certificados.ArquivoPFX := PastaFixtures + ARQ_PFX;
  FACBrNFe.Configuracoes.Certificados.Senha := SENHA_PFX;
  FACBrNFe.SSL.CarregarCertificado;
  AssertEquals('CNPJ do certificado', CNPJ_PFX, FACBrNFe.SSL.CertCNPJ);
end;

initialization
  RegisterTest(TTesteFrmMain);

end.
