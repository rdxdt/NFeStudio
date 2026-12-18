unit udmdnfe;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, DateUtils, DB, ZDataset, ZAbstractRODataset, ZSqlStrings, ZSqlProcessor, ZSqlMonitor,
  ACBrValidador;

type

  { TdmdNFe }

  TdmdNFe = class(TDataModule)
    qryNFeCab: TZQuery;
    qryNFeCabCHNFE: TZRawStringField;
    qryNFeCabVERSAO: TZDoubleField;
    qryNFeCabIDE_CUF: TZInt64Field;
    qryNFeCabIDE_CNF: TZInt64Field;
    qryNFeCabIDE_NATOP: TZRawStringField;
    qryNFeCabIDE_INDPAG: TZRawStringField;
    qryNFeCabIDE_MOD: TZInt64Field;
    qryNFeCabIDE_SERIE: TZInt64Field;
    qryNFeCabIDE_NNF: TZInt64Field;
    qryNFeCabIDE_DHEMI: TZDateTimeField;
    qryNFeCabIDE_DHSAIENT: TZDateTimeField;
    qryNFeCabIDE_HSAIENT: TZTimeField;
    qryNFeCabIDE_TPNF: TZRawStringField;
    qryNFeCabIDE_IDDEST: TZRawStringField;
    qryNFeCabIDE_CMUNFG: TZInt64Field;
    qryNFeCabIDE_TPIMP: TZRawStringField;
    qryNFeCabIDE_TPEMIS: TZRawStringField;
    qryNFeCabIDE_CDV: TZInt64Field;
    qryNFeCabIDE_TPAMB: TZRawStringField;
    qryNFeCabIDE_FINNFE: TZRawStringField;
    qryNFeCabIDE_INDFINAL: TZRawStringField;
    qryNFeCabIDE_INDPRES: TZRawStringField;
    qryNFeCabIDE_INDINTERMED: TZRawStringField;
    qryNFeCabIDE_PROCEMI: TZRawStringField;
    qryNFeCabIDE_VERPROC: TZRawStringField;
    qryNFeCabIDE_DHCONT: TZDateTimeField;
    qryNFeCabIDE_XJUST: TZRawStringField;
    qryNFeCabIDE_CMUNFGIBS: TZInt64Field;
    qryNFeCabIDE_TPNFDEBITO: TZRawStringField;
    qryNFeCabIDE_TPNFCREDITO: TZRawStringField;
    qryNFeCabCOMPRAGOV_TPENTEGOV: TZRawStringField;
    qryNFeCabCOMPRAGOV_PREDUTOR: TZDoubleField;
    qryNFeCabCOMPRAGOV_TPOPERGOV: TZRawStringField;
    qryNFeCabEMIT_CNPJCPF: TZRawStringField;
    qryNFeCabEMIT_XNOME: TZRawStringField;
    qryNFeCabEMIT_XFANT: TZRawStringField;
    qryNFeCabEMIT_XLGR: TZRawStringField;
    qryNFeCabEMIT_NRO: TZRawStringField;
    qryNFeCabEMIT_XCPL: TZRawStringField;
    qryNFeCabEMIT_XBAIRRO: TZRawStringField;
    qryNFeCabEMIT_CMUN: TZInt64Field;
    qryNFeCabEMIT_XMUN: TZRawStringField;
    qryNFeCabEMIT_UF: TZRawStringField;
    qryNFeCabEMIT_CEP: TZInt64Field;
    qryNFeCabEMIT_CPAIS: TZInt64Field;
    qryNFeCabEMIT_XPAIS: TZRawStringField;
    qryNFeCabEMIT_FONE: TZRawStringField;
    qryNFeCabEMIT_IE: TZRawStringField;
    qryNFeCabEMIT_IEST: TZRawStringField;
    qryNFeCabEMIT_IM: TZRawStringField;
    qryNFeCabEMIT_CNAE: TZRawStringField;
    qryNFeCabEMIT_CRT: TZRawStringField;
    qryNFeCabAVULSA_CNPJ: TZRawStringField;
    qryNFeCabAVULSA_XORGAO: TZRawStringField;
    qryNFeCabAVULSA_MATR: TZRawStringField;
    qryNFeCabAVULSA_XAGENTE: TZRawStringField;
    qryNFeCabAVULSA_FONE: TZRawStringField;
    qryNFeCabAVULSA_UF: TZRawStringField;
    qryNFeCabAVULSA_NDAR: TZRawStringField;
    qryNFeCabAVULSA_DEMI: TZDateField;
    qryNFeCabAVULSA_VDAR: TZDoubleField;
    qryNFeCabAVULSA_REPEMI: TZRawStringField;
    qryNFeCabAVULSA_DPAG: TZDateField;
    qryNFeCabDEST_CNPJCPF: TZRawStringField;
    qryNFeCabDEST_IDESTRANGEIRO: TZRawStringField;
    qryNFeCabDEST_XNOME: TZRawStringField;
    qryNFeCabDEST_XLGR: TZRawStringField;
    qryNFeCabDEST_NRO: TZRawStringField;
    qryNFeCabDEST_XCPL: TZRawStringField;
    qryNFeCabDEST_XBAIRRO: TZRawStringField;
    qryNFeCabDEST_CMUN: TZInt64Field;
    qryNFeCabDEST_XMUN: TZRawStringField;
    qryNFeCabDEST_UF: TZRawStringField;
    qryNFeCabDEST_CEP: TZInt64Field;
    qryNFeCabDEST_CPAIS: TZInt64Field;
    qryNFeCabDEST_XPAIS: TZRawStringField;
    qryNFeCabDEST_FONE: TZRawStringField;
    qryNFeCabDEST_INDIEDEST: TZRawStringField;
    qryNFeCabDEST_IE: TZRawStringField;
    qryNFeCabDEST_ISUF: TZRawStringField;
    qryNFeCabDEST_IM: TZRawStringField;
    qryNFeCabDEST_EMAIL: TZRawStringField;
    qryNFeCabRETIRADA_CNPJCPF: TZRawStringField;
    qryNFeCabRETIRADA_XNOME: TZRawStringField;
    qryNFeCabRETIRADA_XLGR: TZRawStringField;
    qryNFeCabRETIRADA_NRO: TZRawStringField;
    qryNFeCabRETIRADA_XCPL: TZRawStringField;
    qryNFeCabRETIRADA_XBAIRRO: TZRawStringField;
    qryNFeCabRETIRADA_CMUN: TZInt64Field;
    qryNFeCabRETIRADA_XMUN: TZRawStringField;
    qryNFeCabRETIRADA_UF: TZRawStringField;
    qryNFeCabRETIRADA_CEP: TZInt64Field;
    qryNFeCabRETIRADA_CPAIS: TZInt64Field;
    qryNFeCabRETIRADA_XPAIS: TZRawStringField;
    qryNFeCabRETIRADA_FONE: TZRawStringField;
    qryNFeCabRETIRADA_EMAIL: TZRawStringField;
    qryNFeCabRETIRADA_IE: TZRawStringField;
    qryNFeCabENTREGA_CNPJCPF: TZRawStringField;
    qryNFeCabENTREGA_XNOME: TZRawStringField;
    qryNFeCabENTREGA_XLGR: TZRawStringField;
    qryNFeCabENTREGA_NRO: TZRawStringField;
    qryNFeCabENTREGA_XCPL: TZRawStringField;
    qryNFeCabENTREGA_XBAIRRO: TZRawStringField;
    qryNFeCabENTREGA_CMUN: TZInt64Field;
    qryNFeCabENTREGA_XMUN: TZRawStringField;
    qryNFeCabENTREGA_UF: TZRawStringField;
    qryNFeCabENTREGA_CEP: TZInt64Field;
    qryNFeCabENTREGA_CPAIS: TZInt64Field;
    qryNFeCabENTREGA_XPAIS: TZRawStringField;
    qryNFeCabENTREGA_FONE: TZRawStringField;
    qryNFeCabENTREGA_EMAIL: TZRawStringField;
    qryNFeCabENTREGA_IE: TZRawStringField;
    qryNFeCabTOT_VBC: TZDoubleField;
    qryNFeCabTOT_VICMS: TZDoubleField;
    qryNFeCabTOT_VICMSDESON: TZDoubleField;
    qryNFeCabTOT_VFCPUFDEST: TZDoubleField;
    qryNFeCabTOT_VICMSUFDEST: TZDoubleField;
    qryNFeCabTOT_VICMSUFREMET: TZDoubleField;
    qryNFeCabTOT_VFCP: TZDoubleField;
    qryNFeCabTOT_VBCST: TZDoubleField;
    qryNFeCabTOT_VST: TZDoubleField;
    qryNFeCabTOT_VFCPST: TZDoubleField;
    qryNFeCabTOT_VFCPSTRET: TZDoubleField;
    qryNFeCabTOT_VPROD: TZDoubleField;
    qryNFeCabTOT_VFRETE: TZDoubleField;
    qryNFeCabTOT_VSEG: TZDoubleField;
    qryNFeCabTOT_VDESC: TZDoubleField;
    qryNFeCabTOT_VII: TZDoubleField;
    qryNFeCabTOT_VIPI: TZDoubleField;
    qryNFeCabTOT_VIPIDEVOL: TZDoubleField;
    qryNFeCabTOT_VPIS: TZDoubleField;
    qryNFeCabTOT_VCOFINS: TZDoubleField;
    qryNFeCabTOT_VOUTRO: TZDoubleField;
    qryNFeCabTOT_VNF: TZDoubleField;
    qryNFeCabTOT_VTOTTRIB: TZDoubleField;
    qryNFeCabTOT_VICMSMONO: TZDoubleField;
    qryNFeCabTOT_VICMSMONORETEN: TZDoubleField;
    qryNFeCabTOT_VICMSMONORET: TZDoubleField;
    qryNFeCabTOT_QBCMONO: TZDoubleField;
    qryNFeCabTOT_QBCMONORETEN: TZDoubleField;
    qryNFeCabTOT_QBCMONORET: TZDoubleField;
    qryNFeCabTOT_VNFTOT: TZDoubleField;
    qryNFeCabISSQNTOT_VSERV: TZDoubleField;
    qryNFeCabISSQNTOT_VBC: TZDoubleField;
    qryNFeCabISSQNTOT_VISS: TZDoubleField;
    qryNFeCabISSQNTOT_VPIS: TZDoubleField;
    qryNFeCabISSQNTOT_VCOFINS: TZDoubleField;
    qryNFeCabISSQNTOT_DCOMPET: TZDateField;
    qryNFeCabISSQNTOT_VDEDUCAO: TZDoubleField;
    qryNFeCabISSQNTOT_VOUTRO: TZDoubleField;
    qryNFeCabISSQNTOT_VDESCINCOND: TZDoubleField;
    qryNFeCabISSQNTOT_VDESCCOND: TZDoubleField;
    qryNFeCabISSQNTOT_VISSRET: TZDoubleField;
    qryNFeCabISSQNTOT_CREGTRIB: TZRawStringField;
    qryNFeCabRETTRIB_VRETPIS: TZDoubleField;
    qryNFeCabRETTRIB_VRETCOFINS: TZDoubleField;
    qryNFeCabRETTRIB_VRETCSLL: TZDoubleField;
    qryNFeCabRETTRIB_VBCIRRF: TZDoubleField;
    qryNFeCabRETTRIB_VIRRF: TZDoubleField;
    qryNFeCabRETTRIB_VBCRETPREV: TZDoubleField;
    qryNFeCabRETTRIB_VRETPREV: TZDoubleField;
    qryNFeCabISTOT_VIS: TZDoubleField;
    qryNFeCabIBSCBSTOT_VBCIBSCBS: TZDoubleField;
    qryNFeCabIBSUFTOT_VDIF: TZDoubleField;
    qryNFeCabIBSUFTOT_VDEVTRIB: TZDoubleField;
    qryNFeCabIBSUFTOT_VIBSUF: TZDoubleField;
    qryNFeCabIBSMUNTOT_VDIF: TZDoubleField;
    qryNFeCabIBSMUNTOT_VDEVTRIB: TZDoubleField;
    qryNFeCabIBSMUNTOT_VIBSMUN: TZDoubleField;
    qryNFeCabIBSTOT_VIBS: TZDoubleField;
    qryNFeCabIBSTOT_VCREDPRES: TZDoubleField;
    qryNFeCabIBSTOT_VCREDPRESCONDSUS: TZDoubleField;
    qryNFeCabCBSTOT_VDIF: TZDoubleField;
    qryNFeCabCBSTOT_VDEVTRIB: TZDoubleField;
    qryNFeCabCBSTOT_VCBS: TZDoubleField;
    qryNFeCabCBSTOT_VCREDPRES: TZDoubleField;
    qryNFeCabCBSTOT_VCREDPRESCONDSUS: TZDoubleField;
    qryNFeCabMONOTOT_VIBSMONO: TZDoubleField;
    qryNFeCabMONOTOT_VCBSMONO: TZDoubleField;
    qryNFeCabMONOTOT_VIBSMONORETEN: TZDoubleField;
    qryNFeCabMONOTOT_VCBSMONORETEN: TZDoubleField;
    qryNFeCabMONOTOT_VIBSMONORET: TZDoubleField;
    qryNFeCabMONOTOT_VCBSMONORET: TZDoubleField;
    qryNFeCabTRANSP_MODFRETE: TZRawStringField;
    qryNFeCabTRANSPORTA_CNPJCPF: TZRawStringField;
    qryNFeCabTRANSPORTA_XNOME: TZRawStringField;
    qryNFeCabTRANSPORTA_IE: TZRawStringField;
    qryNFeCabTRANSPORTA_XENDER: TZRawStringField;
    qryNFeCabTRANSPORTA_XMUN: TZRawStringField;
    qryNFeCabTRANSPORTA_UF: TZRawStringField;
    qryNFeCabRETTRANSP_VSERV: TZDoubleField;
    qryNFeCabRETTRANSP_VBCRET: TZDoubleField;
    qryNFeCabRETTRANSP_PICMSRET: TZDoubleField;
    qryNFeCabRETTRANSP_VICMSRET: TZDoubleField;
    qryNFeCabRETTRANSP_CFOP: TZRawStringField;
    qryNFeCabRETTRANSP_CMUNFG: TZInt64Field;
    qryNFeCabVEICTRANSP_PLACA: TZRawStringField;
    qryNFeCabVEICTRANSP_UF: TZRawStringField;
    qryNFeCabVEICTRANSP_RNTC: TZRawStringField;
    qryNFeCabTRANSP_VAGAO: TZRawStringField;
    qryNFeCabTRANSP_BALSA: TZRawStringField;
    qryNFeCabPAG_VTROCO: TZDoubleField;
    qryNFeCabINTERMED_CNPJ: TZRawStringField;
    qryNFeCabINTERMED_IDCADINTTRAN: TZRawStringField;
    qryNFeCabINFADIC_INFADFISCO: TZRawStringField;
    qryNFeCabINFADIC_INFCPL: TZRawStringField;
    qryNFeCabEXPORTA_UFEMBARQ: TZRawStringField;
    qryNFeCabEXPORTA_XLOCEMBARQ: TZRawStringField;
    qryNFeCabEXPORTA_UFSAIDAPAIS: TZRawStringField;
    qryNFeCabEXPORTA_XLOCEXPORTA: TZRawStringField;
    qryNFeCabEXPORTA_XLOCDESPACHO: TZRawStringField;
    qryNFeCabCOMPRA_XNEMP: TZRawStringField;
    qryNFeCabCOMPRA_XPED: TZRawStringField;
    qryNFeCabCOMPRA_XCONT: TZRawStringField;
    qryNFeCabCANA_SAFRA: TZRawStringField;
    qryNFeCabCANA_REF: TZRawStringField;
    qryNFeCabCANA_QTOTMES: TZDoubleField;
    qryNFeCabCANA_QTOTANT: TZDoubleField;
    qryNFeCabCANA_QTOTGER: TZDoubleField;
    qryNFeCabCANA_VFOR: TZDoubleField;
    qryNFeCabCANA_VTOTDED: TZDoubleField;
    qryNFeCabCANA_VLIQFOR: TZDoubleField;
    qryNFeCabAGRO_UFGUIA: TZRawStringField;
    qryNFeCabAGRO_TPGUIA: TZRawStringField;
    qryNFeCabAGRO_SERIEGUIA: TZRawStringField;
    qryNFeCabAGRO_NGUIA: TZRawStringField;
    qryNFeCabSUPL_QRCODE: TZRawStringField;
    qryNFeCabSUPL_URLCHAVE: TZRawStringField;
    qryNFeCabRESPTEC_CNPJ: TZRawStringField;
    qryNFeCabRESPTEC_XCONTATO: TZRawStringField;
    qryNFeCabRESPTEC_EMAIL: TZRawStringField;
    qryNFeCabRESPTEC_FONE: TZRawStringField;
    qryNFeCabRESPTEC_IDCSRT: TZInt64Field;
    qryNFeCabRESPTEC_HASHCSRT: TZRawStringField;
    qryNFeCabPROT_TPAMB: TZRawStringField;
    qryNFeCabPROT_VERAPLIC: TZRawStringField;
    qryNFeCabPROT_DHRECBTO: TZDateTimeField;
    qryNFeCabPROT_NPROT: TZRawStringField;
    qryNFeCabPROT_DIGVAL: TZRawStringField;
    qryNFeCabPROT_CSTAT: TZInt64Field;
    qryNFeCabPROT_XMOTIVO: TZRawStringField;
    qryNFeCabPROT_CMSG: TZInt64Field;
    qryNFeCabPROT_XMSG: TZRawStringField;
    qryNFeCabTOT_VPRODLIQTOT: TZDoubleField;
    qryNFeDet: TZQuery;
    qryNFeDetCHNFE: TZRawStringField;
    qryNFeDetNITEM: TZInt64Field;
    qryNFeDetCPROD: TZRawStringField;
    qryNFeDetCEAN: TZRawStringField;
    qryNFeDetCBARRA: TZRawStringField;
    qryNFeDetXPROD: TZRawStringField;
    qryNFeDetNCM: TZRawStringField;
    qryNFeDetEXTIPI: TZRawStringField;
    qryNFeDetCFOP: TZRawStringField;
    qryNFeDetUCOM: TZRawStringField;
    qryNFeDetQCOM: TZDoubleField;
    qryNFeDetVUNCOM: TZDoubleField;
    qryNFeDetVPROD: TZDoubleField;
    qryNFeDetCEANTRIB: TZRawStringField;
    qryNFeDetCBARRATRIB: TZRawStringField;
    qryNFeDetUTRIB: TZRawStringField;
    qryNFeDetQTRIB: TZDoubleField;
    qryNFeDetVUNTRIB: TZDoubleField;
    qryNFeDetVFRETE: TZDoubleField;
    qryNFeDetVSEG: TZDoubleField;
    qryNFeDetVDESC: TZDoubleField;
    qryNFeDetVOUTRO: TZDoubleField;
    qryNFeDetINDTOT: TZRawStringField;
    qryNFeDetXPED: TZRawStringField;
    qryNFeDetNITEMPED: TZRawStringField;
    qryNFeDetNRECOPI: TZRawStringField;
    qryNFeDetNFCI: TZRawStringField;
    qryNFeDetCEST: TZRawStringField;
    qryNFeDetINDESCALA: TZRawStringField;
    qryNFeDetCNPJFAB: TZRawStringField;
    qryNFeDetCBENEF: TZRawStringField;
    qryNFeDetINDBEMMOVELUSADO: TZRawStringField;
    qryNFeDetVEIC_TPOP: TZRawStringField;
    qryNFeDetVEIC_CHASSI: TZRawStringField;
    qryNFeDetVEIC_CCOR: TZRawStringField;
    qryNFeDetVEIC_XCOR: TZRawStringField;
    qryNFeDetVEIC_POT: TZRawStringField;
    qryNFeDetVEIC_CILIN: TZRawStringField;
    qryNFeDetVEIC_PESOL: TZRawStringField;
    qryNFeDetVEIC_PESOB: TZRawStringField;
    qryNFeDetVEIC_NSERIE: TZRawStringField;
    qryNFeDetVEIC_TPCOMB: TZRawStringField;
    qryNFeDetVEIC_NMOTOR: TZRawStringField;
    qryNFeDetVEIC_CMT: TZRawStringField;
    qryNFeDetVEIC_DIST: TZRawStringField;
    qryNFeDetVEIC_ANOMOD: TZInt64Field;
    qryNFeDetVEIC_ANOFAB: TZInt64Field;
    qryNFeDetVEIC_TPPINT: TZRawStringField;
    qryNFeDetVEIC_TPVEIC: TZInt64Field;
    qryNFeDetVEIC_ESPVEIC: TZInt64Field;
    qryNFeDetVEIC_VIN: TZRawStringField;
    qryNFeDetVEIC_CONDVEIC: TZRawStringField;
    qryNFeDetVEIC_CMOD: TZRawStringField;
    qryNFeDetVEIC_CCORDENATRAN: TZRawStringField;
    qryNFeDetVEIC_LOTA: TZInt64Field;
    qryNFeDetVEIC_TPREST: TZInt64Field;
    qryNFeDetCOMB_CPRODANP: TZInt64Field;
    qryNFeDetCOMB_PMIXGN: TZDoubleField;
    qryNFeDetCOMB_DESCANP: TZRawStringField;
    qryNFeDetCOMB_PGLP: TZDoubleField;
    qryNFeDetCOMB_PGNN: TZDoubleField;
    qryNFeDetCOMB_PGNI: TZDoubleField;
    qryNFeDetCOMB_VPART: TZDoubleField;
    qryNFeDetCOMB_CODIF: TZRawStringField;
    qryNFeDetCOMB_QTEMP: TZDoubleField;
    qryNFeDetCOMB_UFCONS: TZRawStringField;
    qryNFeDetCOMB_PBIO: TZDoubleField;
    qryNFeDetCIDE_QBCPROD: TZDoubleField;
    qryNFeDetCIDE_VALIQPROD: TZDoubleField;
    qryNFeDetCIDE_VCIDE: TZDoubleField;
    qryNFeDetCOMB_VBCICMS: TZDoubleField;
    qryNFeDetCOMB_VICMS: TZDoubleField;
    qryNFeDetCOMB_VBCICMSST: TZDoubleField;
    qryNFeDetCOMB_VICMSST: TZDoubleField;
    qryNFeDetCOMB_VBCICMSSTDEST: TZDoubleField;
    qryNFeDetCOMB_VICMSSTDEST: TZDoubleField;
    qryNFeDetCOMB_VBCICMSSTCONS: TZDoubleField;
    qryNFeDetCOMB_VICMSSTCONS: TZDoubleField;
    qryNFeDetCOMB_UFCONSST: TZRawStringField;
    qryNFeDetENCERRANTE_NBICO: TZInt64Field;
    qryNFeDetENCERRANTE_NBOMBA: TZInt64Field;
    qryNFeDetENCERRANTE_NTANQUE: TZInt64Field;
    qryNFeDetENCERRANTE_VENCINI: TZDoubleField;
    qryNFeDetENCERRANTE_VENCFIN: TZDoubleField;
    qryNFeDetVTOTTRIB: TZDoubleField;
    qryNFeDetICMS_ORIG: TZRawStringField;
    qryNFeDetICMS_CST: TZRawStringField;
    qryNFeDetICMS_CSOSN: TZRawStringField;
    qryNFeDetICMS_MODBC: TZRawStringField;
    qryNFeDetICMS_PREDBC: TZDoubleField;
    qryNFeDetICMS_VBC: TZDoubleField;
    qryNFeDetICMS_PICMS: TZDoubleField;
    qryNFeDetICMS_VICMS: TZDoubleField;
    qryNFeDetICMS_MODBCST: TZRawStringField;
    qryNFeDetICMS_PMVAST: TZDoubleField;
    qryNFeDetICMS_PREDBCST: TZDoubleField;
    qryNFeDetICMS_VBCST: TZDoubleField;
    qryNFeDetICMS_PICMSST: TZDoubleField;
    qryNFeDetICMS_VICMSST: TZDoubleField;
    qryNFeDetICMS_UFST: TZRawStringField;
    qryNFeDetICMS_PBCOP: TZDoubleField;
    qryNFeDetICMS_VBCSTRET: TZDoubleField;
    qryNFeDetICMS_VICMSSTRET: TZDoubleField;
    qryNFeDetICMS_MOTDESICMS: TZRawStringField;
    qryNFeDetICMS_PCREDSN: TZDoubleField;
    qryNFeDetICMS_VCREDICMSSN: TZDoubleField;
    qryNFeDetICMS_VBCSTDEST: TZDoubleField;
    qryNFeDetICMS_VICMSSTDEST: TZDoubleField;
    qryNFeDetICMS_VICMSDESON: TZDoubleField;
    qryNFeDetICMS_VICMSOP: TZDoubleField;
    qryNFeDetICMS_PDIF: TZDoubleField;
    qryNFeDetICMS_VICMSDIF: TZDoubleField;
    qryNFeDetICMS_VBCFCP: TZDoubleField;
    qryNFeDetICMS_PFCP: TZDoubleField;
    qryNFeDetICMS_VFCP: TZDoubleField;
    qryNFeDetICMS_VBCFCPST: TZDoubleField;
    qryNFeDetICMS_PFCPST: TZDoubleField;
    qryNFeDetICMS_VFCPST: TZDoubleField;
    qryNFeDetICMS_VBCFCPSTRET: TZDoubleField;
    qryNFeDetICMS_PFCPSTRET: TZDoubleField;
    qryNFeDetICMS_VFCPSTRET: TZDoubleField;
    qryNFeDetICMS_PST: TZDoubleField;
    qryNFeDetICMS_PREDBCEFET: TZDoubleField;
    qryNFeDetICMS_VBCEFET: TZDoubleField;
    qryNFeDetICMS_PICMSEFET: TZDoubleField;
    qryNFeDetICMS_VICMSEFET: TZDoubleField;
    qryNFeDetICMS_VICMSSUBSTITUTO: TZDoubleField;
    qryNFeDetICMS_VICMSSTDESON: TZDoubleField;
    qryNFeDetICMS_MOTDESICMSST: TZRawStringField;
    qryNFeDetICMS_PFCPDIF: TZDoubleField;
    qryNFeDetICMS_VFCPDIF: TZDoubleField;
    qryNFeDetICMS_VFCPEFET: TZDoubleField;
    qryNFeDetICMS_ADREMICMS: TZDoubleField;
    qryNFeDetICMS_VICMSMONO: TZDoubleField;
    qryNFeDetICMS_QBCMONO: TZDoubleField;
    qryNFeDetICMS_ADREMICMSRETEN: TZDoubleField;
    qryNFeDetICMS_VICMSMONORETEN: TZDoubleField;
    qryNFeDetICMS_QBCMONORETEN: TZDoubleField;
    qryNFeDetICMS_PREDADREM: TZDoubleField;
    qryNFeDetICMS_MOTREDADREM: TZRawStringField;
    qryNFeDetICMS_VICMSMONOOP: TZDoubleField;
    qryNFeDetICMS_VICMSMONODIF: TZDoubleField;
    qryNFeDetICMS_ADREMICMSRET: TZDoubleField;
    qryNFeDetICMS_VICMSMONORET: TZDoubleField;
    qryNFeDetICMS_QBCMONORET: TZDoubleField;
    qryNFeDetICMS_INDDEDUZDESON: TZRawStringField;
    qryNFeDetICMS_CBENEFRBC: TZRawStringField;
    qryNFeDetIPI_CLENQ: TZRawStringField;
    qryNFeDetIPI_CNPJPROD: TZRawStringField;
    qryNFeDetIPI_CSELO: TZRawStringField;
    qryNFeDetIPI_QSELO: TZInt64Field;
    qryNFeDetIPI_CENQ: TZRawStringField;
    qryNFeDetIPI_CST: TZRawStringField;
    qryNFeDetIPI_VBC: TZDoubleField;
    qryNFeDetIPI_QUNID: TZDoubleField;
    qryNFeDetIPI_VUNID: TZDoubleField;
    qryNFeDetIPI_PIPI: TZDoubleField;
    qryNFeDetIPI_VIPI: TZDoubleField;
    qryNFeDetII_VBC: TZDoubleField;
    qryNFeDetII_VDESPADU: TZDoubleField;
    qryNFeDetII_VII: TZDoubleField;
    qryNFeDetII_VIOF: TZDoubleField;
    qryNFeDetPIS_CST: TZRawStringField;
    qryNFeDetPIS_VBC: TZDoubleField;
    qryNFeDetPIS_PPIS: TZDoubleField;
    qryNFeDetPIS_VPIS: TZDoubleField;
    qryNFeDetPIS_QBCPROD: TZDoubleField;
    qryNFeDetPIS_VALIQPROD: TZDoubleField;
    qryNFeDetPISST_VBC: TZDoubleField;
    qryNFeDetPISST_PPIS: TZDoubleField;
    qryNFeDetPISST_QBCPROD: TZDoubleField;
    qryNFeDetPISST_VALIQPROD: TZDoubleField;
    qryNFeDetPISST_VPIS: TZDoubleField;
    qryNFeDetPISST_INDSOMAPISST: TZRawStringField;
    qryNFeDetCOFINS_CST: TZRawStringField;
    qryNFeDetCOFINS_VBC: TZDoubleField;
    qryNFeDetCOFINS_PCOFINS: TZDoubleField;
    qryNFeDetCOFINS_VCOFINS: TZDoubleField;
    qryNFeDetCOFINS_VBCPROD: TZDoubleField;
    qryNFeDetCOFINS_QBCPROD: TZDoubleField;
    qryNFeDetCOFINS_VALIQPROD: TZDoubleField;
    qryNFeDetCOFINSST_VBC: TZDoubleField;
    qryNFeDetCOFINSST_PCOFINS: TZDoubleField;
    qryNFeDetCOFINSST_QBCPROD: TZDoubleField;
    qryNFeDetCOFINSST_VALIQPROD: TZDoubleField;
    qryNFeDetCOFINSST_VCOFINS: TZDoubleField;
    qryNFeDetCOFINSST_INDSOMACOFINSST: TZRawStringField;
    qryNFeDetISSQN_VBC: TZDoubleField;
    qryNFeDetISSQN_VALIQ: TZDoubleField;
    qryNFeDetISSQN_VISSQN: TZDoubleField;
    qryNFeDetISSQN_CMUNFG: TZInt64Field;
    qryNFeDetISSQN_CLISTSERV: TZRawStringField;
    qryNFeDetISSQN_CSITTRIB: TZRawStringField;
    qryNFeDetISSQN_VDEDUCAO: TZDoubleField;
    qryNFeDetISSQN_VOUTRO: TZDoubleField;
    qryNFeDetISSQN_VDESCINCOND: TZDoubleField;
    qryNFeDetISSQN_VDESCCOND: TZDoubleField;
    qryNFeDetISSQN_INDISSRET: TZRawStringField;
    qryNFeDetISSQN_VISSRET: TZDoubleField;
    qryNFeDetISSQN_INDISS: TZRawStringField;
    qryNFeDetISSQN_CSERVICO: TZRawStringField;
    qryNFeDetISSQN_CMUN: TZInt64Field;
    qryNFeDetISSQN_CPAIS: TZInt64Field;
    qryNFeDetISSQN_NPROCESSO: TZRawStringField;
    qryNFeDetISSQN_INDINCENTIVO: TZRawStringField;
    qryNFeDetICMSUFDEST_VBCUFDEST: TZDoubleField;
    qryNFeDetICMSUFDEST_VBCFCPUFDEST: TZDoubleField;
    qryNFeDetICMSUFDEST_PFCPUFDEST: TZDoubleField;
    qryNFeDetICMSUFDEST_PICMSUFDEST: TZDoubleField;
    qryNFeDetICMSUFDEST_PICMSINTER: TZDoubleField;
    qryNFeDetICMSUFDEST_PICMSINTERPART: TZDoubleField;
    qryNFeDetICMSUFDEST_VFCPUFDEST: TZDoubleField;
    qryNFeDetICMSUFDEST_VICMSUFDEST: TZDoubleField;
    qryNFeDetICMSUFDEST_VICMSUFREMET: TZDoubleField;
    qryNFeDetIS_CSTIS: TZRawStringField;
    qryNFeDetIS_CCLASSTRIBIS: TZRawStringField;
    qryNFeDetIS_VBCIS: TZDoubleField;
    qryNFeDetIS_PIS: TZDoubleField;
    qryNFeDetIS_PISESPEC: TZDoubleField;
    qryNFeDetIS_UTRIB: TZRawStringField;
    qryNFeDetIS_QTRIB: TZDoubleField;
    qryNFeDetIS_VIS: TZDoubleField;
    qryNFeDetIBSCBS_CST: TZRawStringField;
    qryNFeDetIBSCBS_CCLASSTRIB: TZRawStringField;
    qryNFeDetIBSCBS_VBC: TZDoubleField;
    qryNFeDetIBSUF_PIBSUF: TZDoubleField;
    qryNFeDetIBSUF_PDIF: TZDoubleField;
    qryNFeDetIBSUF_VDIF: TZDoubleField;
    qryNFeDetIBSUF_VDEVTRIB: TZDoubleField;
    qryNFeDetIBSUF_PREDALIQ: TZDoubleField;
    qryNFeDetIBSUF_PALIQEFET: TZDoubleField;
    qryNFeDetIBSUF_VIBSUF: TZDoubleField;
    qryNFeDetIBSMUN_PIBSMUN: TZDoubleField;
    qryNFeDetIBSMUN_PDIF: TZDoubleField;
    qryNFeDetIBSMUN_VDIF: TZDoubleField;
    qryNFeDetIBSMUN_VDEVTRIB: TZDoubleField;
    qryNFeDetIBSMUN_PREDALIQ: TZDoubleField;
    qryNFeDetIBSMUN_PALIQEFET: TZDoubleField;
    qryNFeDetIBSMUN_VIBSMUN: TZDoubleField;
    qryNFeDetCBS_PCBS: TZDoubleField;
    qryNFeDetCBS_PDIF: TZDoubleField;
    qryNFeDetCBS_VDIF: TZDoubleField;
    qryNFeDetCBS_VDEVTRIB: TZDoubleField;
    qryNFeDetCBS_PREDALIQ: TZDoubleField;
    qryNFeDetCBS_PALIQEFET: TZDoubleField;
    qryNFeDetCBS_VCBS: TZDoubleField;
    qryNFeDetTRIBREG_CSTREG: TZRawStringField;
    qryNFeDetTRIBREG_CCLASSTRIBREG: TZRawStringField;
    qryNFeDetTRIBREG_PALIQEFETREGIBSUF: TZDoubleField;
    qryNFeDetTRIBREG_VTRIBREGIBSUF: TZDoubleField;
    qryNFeDetTRIBREG_PALIQEFETREGIBSMUN: TZDoubleField;
    qryNFeDetTRIBREG_VTRIBREGIBSMUN: TZDoubleField;
    qryNFeDetTRIBREG_PALIQEFETREGCBS: TZDoubleField;
    qryNFeDetTRIBREG_VTRIBREGCBS: TZDoubleField;
    qryNFeDetIBSCREDPRES_CCREDPRES: TZRawStringField;
    qryNFeDetIBSCREDPRES_PCREDPRES: TZDoubleField;
    qryNFeDetIBSCREDPRES_VCREDPRES: TZDoubleField;
    qryNFeDetIBSCREDPRES_VCREDPRESCONDSUS: TZDoubleField;
    qryNFeDetCBSCREDPRES_CCREDPRES: TZRawStringField;
    qryNFeDetCBSCREDPRES_PCREDPRES: TZDoubleField;
    qryNFeDetCBSCREDPRES_VCREDPRES: TZDoubleField;
    qryNFeDetCBSCREDPRES_VCREDPRESCONDSUS: TZDoubleField;
    qryNFeDetTRIBCOMPRAGOV_PALIQIBSUF: TZDoubleField;
    qryNFeDetTRIBCOMPRAGOV_VTRIBIBSUF: TZDoubleField;
    qryNFeDetTRIBCOMPRAGOV_PALIQIBSMUN: TZDoubleField;
    qryNFeDetTRIBCOMPRAGOV_VTRIBIBSMUN: TZDoubleField;
    qryNFeDetTRIBCOMPRAGOV_PALIQCBS: TZDoubleField;
    qryNFeDetTRIBCOMPRAGOV_VTRIBCBS: TZDoubleField;
    qryNFeDetMONO_QBCMONO: TZDoubleField;
    qryNFeDetMONO_ADREMIBS: TZDoubleField;
    qryNFeDetMONO_ADREMCBS: TZDoubleField;
    qryNFeDetMONO_VIBSMONO: TZDoubleField;
    qryNFeDetMONO_VCBSMONO: TZDoubleField;
    qryNFeDetMONO_QBCMONORETEN: TZDoubleField;
    qryNFeDetMONO_ADREMIBSRETEN: TZDoubleField;
    qryNFeDetMONO_VIBSMONORETEN: TZDoubleField;
    qryNFeDetMONO_ADREMCBSRETEN: TZDoubleField;
    qryNFeDetMONO_VCBSMONORETEN: TZDoubleField;
    qryNFeDetMONO_QBCMONORET: TZDoubleField;
    qryNFeDetMONO_ADREMIBSRET: TZDoubleField;
    qryNFeDetMONO_VIBSMONORET: TZDoubleField;
    qryNFeDetMONO_ADREMCBSRET: TZDoubleField;
    qryNFeDetMONO_VCBSMONORET: TZDoubleField;
    qryNFeDetMONO_PDIFIBS: TZDoubleField;
    qryNFeDetMONO_VIBSMONODIF: TZDoubleField;
    qryNFeDetMONO_PDIFCBS: TZDoubleField;
    qryNFeDetMONO_VCBSMONODIF: TZDoubleField;
    qryNFeDetMONO_VTOTIBSMONOITEM: TZDoubleField;
    qryNFeDetMONO_VTOTCBSMONOITEM: TZDoubleField;
    qryNFeDetTRANSFCRED_VIBS: TZDoubleField;
    qryNFeDetTRANSFCRED_VCBS: TZDoubleField;
    qryNFeDetCREDPRESIBSZFM_TPCREDPRESIBSZFM: TZRawStringField;
    qryNFeDetCREDPRESIBSZFM_VCREDPRESIBSZFM: TZDoubleField;
    qryNFeDetPDEVOL: TZDoubleField;
    qryNFeDetVIPIDEVOL: TZDoubleField;
    qryNFeDetINFADPROD: TZRawStringField;
    qryNFeDetOBSCONT_XCAMPO: TZRawStringField;
    qryNFeDetOBSCONT_XTEXTO: TZRawStringField;
    qryNFeDetOBSFISCO_XCAMPO: TZRawStringField;
    qryNFeDetOBSFISCO_XTEXTO: TZRawStringField;
    qryNFeDetVITEM: TZDoubleField;
    qryNFeDetVUNCOMLIQ: TZDoubleField;
    qryNFeDetVPRODLIQ: TZDoubleField;
    qryNFeDetICMS_VICMSPREVISTO: TZDoubleField;
    qryNFePgt: TZQuery;
    qryNFePgtCHNFE: TZRawStringField;
    qryNFePgtSEQ: TZInt64Field;
    qryNFePgtINDPAG: TZRawStringField;
    qryNFePgtTPAG: TZRawStringField;
    qryNFePgtXPAG: TZRawStringField;
    qryNFePgtVPAG: TZDoubleField;
    qryNFePgtTPINTEGRA: TZRawStringField;
    qryNFePgtCNPJ: TZRawStringField;
    qryNFePgtTBAND: TZRawStringField;
    qryNFePgtCAUT: TZRawStringField;
    qryNFePgtDPAG: TZDateField;
    qryNFePgtCNPJPAG: TZRawStringField;
    qryNFePgtUFPAG: TZRawStringField;
    qryNFePgtCNPJRECEB: TZRawStringField;
    qryNFePgtIDTERMPAG: TZRawStringField;
    qryNFeVol: TZQuery;
    qryNFeVolCHNFE: TZRawStringField;
    qryNFeVolSEQ: TZInt64Field;
    qryNFeVolQVOL: TZInt64Field;
    qryNFeVolESP: TZRawStringField;
    qryNFeVolMARCA: TZRawStringField;
    qryNFeVolNVOL: TZRawStringField;
    qryNFeVolPESOL: TZDoubleField;
    qryNFeVolPESOB: TZDoubleField;
    qryNFeDup: TZQuery;
    qryNFeDupCHNFE: TZRawStringField;
    qryNFeDupSEQ: TZInt64Field;
    qryNFeDupNDUP: TZRawStringField;
    qryNFeDupDVENC: TZDateField;
    qryNFeDupVDUP: TZDoubleField;
    qryNFeFat: TZQuery;
    qryNFeFatCHNFE: TZRawStringField;
    qryNFeFatNFAT: TZRawStringField;
    qryNFeFatVORIG: TZDoubleField;
    qryNFeFatVDESC: TZDoubleField;
    qryNFeFatVLIQ: TZDoubleField;
    dtsNFeCab: TDataSource;
    qryNFeDetDFeRef: TZQuery;
    qryNFeDetDFeRefCHNFE: TZRawStringField;
    qryNFeDetDFeRefNITEM: TZInt64Field;
    qryNFeDetDFeRefSEQ: TZInt64Field;
    qryNFeDetDFeRefCHAVEACESSO: TZRawStringField;
    qryNFeDetDFeRefNITEMREF: TZInt64Field;
    qryNFeDetDFeRefINDREFPERDA: TZRawStringField;
    dtsNFeDet: TDataSource;
    qryNFeCabPeriodo: TZQuery;
    qryNFeXML: TZQuery;
    qryTotaisSintetico: TZQuery;
    dtsTotaisSintetico: TDataSource;
    sqlCreateTables: TZSQLProcessor;
    cmdInsNFeCab: TZQuery;
    cmdDelNFeCab: TZQuery;
    cmdInsNFeDet: TZQuery;
    cmdDelNFeDet: TZQuery;
    cmdInsNFeFat: TZQuery;
    cmdDelNFeFat: TZQuery;
    cmdInsNFeDup: TZQuery;
    cmdDelNFeDup: TZQuery;
    cmdInsNFeVol: TZQuery;
    cmdDelNFeVol: TZQuery;
    cmdInsNFePgt: TZQuery;
    cmdDelNFePgt: TZQuery;
    cmdInsNFeDetDFeRef: TZQuery;
    cmdDelNFeDetDFeRef: TZQuery;
    monSQL: TZSQLMonitor;
    procedure CampoCNPJCPFGetText(Sender: TField; var AText: string; DisplayText: boolean);
    procedure CampoCEPGetText(Sender: TField; var AText: string; DisplayText: boolean);
    procedure monSQLTrace(Sender: TObject; Event: TZLoggingEvent; var LogTrace: Boolean);
  private

  public
    procedure CriarTabelas;
    procedure FiltrarNFeCab(DataInicial, DataFinal: TDateTime);
    function ObterPeriodoNFeCab(out DataInicial, DataFinal: TDateTime): Boolean;
    function ObterXMLNFe(const Chave: string): string;
    procedure AbrirTotaisSintetico;
  end;

var
  dmdNFe: TdmdNFe;

implementation

uses
  TypInfo, ZDbcLogging, ulog;

{$R *.lfm}

const
  FORMATO_DATA_SQLITE = 'yyyy-mm-dd';

{ TdmdNFe }

procedure TdmdNFe.CriarTabelas;
begin
  LogVerboso('dmdNFe', 'Criando as tabelas ausentes');
  sqlCreateTables.Execute;
end;

procedure TdmdNFe.monSQLTrace(Sender: TObject; Event: TZLoggingEvent; var LogTrace: Boolean);
var
  Texto: string;
begin
  // o monitor fica sempre ativo; o SQL só é gravado no modo debug.
  // Event.AsString não é usado: repete a data/hora com os minutos trocados pelo mês
  if LogAtivo(nlDebug) then
  begin
    Texto := GetEnumName(TypeInfo(TZLoggingCategory), Ord(Event.Category)) + ': ' + Event.Message;
    if Event.Error <> '' then
      Texto := Texto + LineEnding + Format('Erro %d: %s', [Event.ErrorCodeOrAffectedRows, Event.Error])
    else if Event.ErrorCodeOrAffectedRows > 0 then
      Texto := Texto + LineEnding + Format('Linhas afetadas: %d', [Event.ErrorCodeOrAffectedRows]);
    LogDebug('SQL', Texto);
  end;
  // não acumula os eventos na TraceList do monitor
  LogTrace := False;
end;

procedure TdmdNFe.FiltrarNFeCab(DataInicial, DataFinal: TDateTime);
begin
  qryNFeCab.Close;
  // a hora é descartada: a query compara por dia, incluindo o dia final inteiro
  qryNFeCab.ParamByName('DATA_INICIAL').AsDate := DateOf(DataInicial);
  qryNFeCab.ParamByName('DATA_FINAL').AsDate := DateOf(DataFinal);
  qryNFeCab.Open;
end;

function TdmdNFe.ObterPeriodoNFeCab(out DataInicial, DataFinal: TDateTime): Boolean;
begin
  DataInicial := 0;
  DataFinal := 0;
  qryNFeCabPeriodo.Open;
  try
    Result := not qryNFeCabPeriodo.FieldByName('DATA_INICIAL').IsNull;
    if Result then
    begin
      // colunas calculadas vêm do Zeos como texto; DATE() do SQLite garante o formato
      DataInicial := ScanDateTime(FORMATO_DATA_SQLITE, qryNFeCabPeriodo.FieldByName('DATA_INICIAL').AsString);
      DataFinal := ScanDateTime(FORMATO_DATA_SQLITE, qryNFeCabPeriodo.FieldByName('DATA_FINAL').AsString);
    end;
  finally
    qryNFeCabPeriodo.Close;
  end;
end;

function TdmdNFe.ObterXMLNFe(const Chave: string): string;
begin
  qryNFeXML.ParamByName('CHNFE').AsString := Chave;
  qryNFeXML.Open;
  try
    Result := qryNFeXML.FieldByName('XML').AsString;
  finally
    qryNFeXML.Close;
  end;
end;

procedure TdmdNFe.AbrirTotaisSintetico;
begin
  qryTotaisSintetico.Close;
  // mesmo período do último FiltrarNFeCab, para o relatório refletir as notas do grid.
  // No SQL, TOTAL() em vez de SUM(): o Zeos tipa colunas calculadas pela primeira linha e o
  // SQLite guarda NUMERIC sem casas (ex.: 100.00) como INTEGER; um SUM() inteiro no primeiro dia
  // virava campo Int64 e truncava os demais. TOTAL() sempre retorna REAL (0.0 sem valores).
  qryTotaisSintetico.ParamByName('DATA_INICIAL').Value := qryNFeCab.ParamByName('DATA_INICIAL').Value;
  qryTotaisSintetico.ParamByName('DATA_FINAL').Value := qryNFeCab.ParamByName('DATA_FINAL').Value;
  qryTotaisSintetico.Open;
end;

procedure TdmdNFe.CampoCNPJCPFGetText(Sender: TField; var AText: string;
  DisplayText: boolean);
begin
  if DisplayText then
    AText := FormatarCNPJouCPF(Sender.AsString)
  else
    AText := Sender.AsString;
end;

procedure TdmdNFe.CampoCEPGetText(Sender: TField; var AText: string;
  DisplayText: boolean);
begin
  // CEP gravado como INTEGER perde os zeros à esquerda (01310100 -> 1310100)
  if Sender.IsNull then
    AText := ''
  else if DisplayText then
    AText := FormatarCEP(Format('%.8d', [Sender.AsInteger]))
  else
    AText := Sender.AsString;
end;

end.

