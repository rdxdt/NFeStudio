program nfestudio;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}
  cthreads,
  clocale,
  {$ENDIF}
  {$IFDEF HASAMIGA}
  athreads,
  {$ENDIF}
  Interfaces, // this includes the LCL widgetset
  Forms, zcomponent, ulog, ufrmmain, datetimectrls, udmdnfe, ufrmconfig, uprocessadornfe, ufrmaguarde,
  ufrmnfedetalhes, ufrmimprimirdanfe, ureltotalsintetico, ufrmrelatorios,
  uemissaonfe, ufrmemissaonfe, usaenfce, ufrmsaenfce
  { you can add units after this };

{$R *.res}

begin
  RequireDerivedFormResource:=True;
  Application.Scaled:=True;
  {$PUSH}{$WARN 5044 OFF}
  Application.MainFormOnTaskbar:=True;
  {$POP}
  Application.Initialize;
  Application.CreateForm(TdmdNFe, dmdNFe);
  Application.CreateForm(TfrmMain, frmMain);
  Application.Run;
end.

