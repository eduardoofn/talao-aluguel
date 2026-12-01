import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/morador.dart';
import '../util/formatos.dart';

class ReciboDados {
  final Morador m;
  final int mes0; // 0 = janeiro
  final int ano;
  final DateTime emissao;
  final String recebedor;
  final bool assinatura;

  const ReciboDados({
    required this.m,
    required this.mes0,
    required this.ano,
    required this.emissao,
    required this.recebedor,
    required this.assinatura,
  });

  DateTime get vencimento => dataVencimento(m.venc, mes0, ano);
  String get mesRef => '${(mes0 + 1).toString().padLeft(2, '0')}/$ano';

  String get nomeArquivo =>
      'Recibo-${semAcento(m.nome).replaceAll(RegExp(r'\s+'), '-')}-${(mes0 + 1).toString().padLeft(2, '0')}-$ano';

  String get texto => [
        'RECIBO DE ALUGUEL — ${brl(m.valor)}',
        '',
        'Recebi do(a) Sr(a) ${m.nome}, CPF ${m.cpf.isEmpty ? '—' : m.cpf}, a quantia de ${extenso(m.valor)} (${brl(m.valor)}),',
        'referente ao aluguel do imóvel que ocupa à ${m.endereco}.',
        'Mês de referência: ${meses[mes0]} de $ano — vencimento em ${ddmmaaaa(vencimento)}.',
        '',
        '${limpaCidade(m.cidade)}, ${porExtensoData(emissao)}.',
      ].join('\n');
}

class _Fontes {
  final pw.Font narrow, narrowSemi, narrowBold, mono, monoBold;
  _Fontes(this.narrow, this.narrowSemi, this.narrowBold, this.mono, this.monoBold);
}

_Fontes? _cache;
Future<_Fontes> _fontes() async {
  if (_cache != null) return _cache!;
  Future<pw.Font> f(String n) async => pw.Font.ttf(await rootBundle.load('assets/fonts/$n.ttf'));
  _cache = _Fontes(
    await f('ArchivoNarrow-Regular'),
    await f('ArchivoNarrow-SemiBold'),
    await f('ArchivoNarrow-Bold'),
    await f('CourierPrime-Regular'),
    await f('CourierPrime-Bold'),
  );
  return _cache!;
}

// cores do talão
final _paper = PdfColor.fromInt(0xFFF3F0E7);
final _tint = PdfColor.fromInt(0xFFE4EADF);
final _ink = PdfColor.fromInt(0xFF1C2229);
final _stamp = PdfColor.fromInt(0xFF9E2B25);
final _muted = PdfColor.fromInt(0xFF6B6F66);
final _stubInk = PdfColor.fromInt(0xFF33452F);
final _stubMuted = PdfColor.fromInt(0xFF5E6B5B);
final _dash = PdfColor.fromInt(0xFF9FAC9C);
final _dots = PdfColor.fromInt(0xFFA9A499);
final _borda = PdfColor.fromInt(0xFFC2BDB0);

const double alturaRecibo = 130 * PdfPageFormat.mm;
const double larguraRecibo = 170 * PdfPageFormat.mm;

pw.Widget _recibo(ReciboDados d, _Fontes f) {
  final m = d.m;

  pw.Widget vertical(String t, pw.TextStyle s) => pw.Transform.rotateBox(
        angle: math.pi / 2,
        child: pw.Text(t, style: s, maxLines: 1),
      );

  pw.Widget linha(String rotulo, String valor) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Text(rotulo.toUpperCase(),
              style: pw.TextStyle(font: f.narrowSemi, fontSize: 7.5, letterSpacing: 1.3, color: _muted)),
          pw.SizedBox(height: 1.5),
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 1.5, left: 1),
            decoration: pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: _dots, width: 0.8, style: pw.BorderStyle.dotted)),
            ),
            child: pw.Text(valor, style: pw.TextStyle(font: f.monoBold, fontSize: 10.5, color: _ink)),
          ),
        ],
      );

  final stub = pw.Container(
    width: 14 * PdfPageFormat.mm,
    padding: const pw.EdgeInsets.symmetric(vertical: 10),
    decoration: pw.BoxDecoration(
      color: _tint,
      border: pw.Border(right: pw.BorderSide(color: _dash, width: 1.4, style: pw.BorderStyle.dashed)),
    ),
    child: pw.Column(
      children: [
        vertical('${mes3[d.mes0]} ${d.ano}',
            pw.TextStyle(font: f.narrowBold, fontSize: 10, letterSpacing: 2, color: _stubInk)),
        pw.Expanded(
          child: pw.Center(
            child: vertical(m.nome.toUpperCase(),
                pw.TextStyle(font: f.narrow, fontSize: 7.5, letterSpacing: 1.5, color: _stubMuted)),
          ),
        ),
        vertical(brl(m.valor), pw.TextStyle(font: f.mono, fontSize: 9, letterSpacing: 0.6, color: _stubInk)),
      ],
    ),
  );

  final assinatura = d.assinatura
      ? <pw.Widget>[
          pw.SizedBox(height: 9 * PdfPageFormat.mm),
          pw.Container(width: 75 * PdfPageFormat.mm, height: 0.8, color: _ink),
          if (d.recebedor.trim().isNotEmpty) ...[
            pw.SizedBox(height: 3),
            pw.Text(d.recebedor.trim(), style: pw.TextStyle(font: f.mono, fontSize: 9.5, color: _ink)),
          ],
          pw.SizedBox(height: 2),
          pw.Text('ASSINATURA DE QUEM RECEBEU',
              style: pw.TextStyle(font: f.narrowSemi, fontSize: 7, letterSpacing: 1.5, color: _muted)),
        ]
      : <pw.Widget>[];

  final corpo = pw.Padding(
    padding: const pw.EdgeInsets.fromLTRB(20, 16, 20, 14),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 6),
          decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _ink, width: 1.2))),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('RECIBO DE ALUGUEL',
                  style: pw.TextStyle(font: f.narrowBold, fontSize: 15, letterSpacing: 3, color: _ink)),
              pw.Text('REF ${d.mesRef}\nVENC ${ddmmaaaa(d.vencimento)}',
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(font: f.mono, fontSize: 8.5, letterSpacing: 0.5, color: _muted)),
            ],
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Container(
            padding: const pw.EdgeInsets.all(1.6),
            decoration: pw.BoxDecoration(border: pw.Border.all(color: _stamp, width: 2)),
            child: pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: pw.BoxDecoration(border: pw.Border.all(color: _stamp, width: 0.8)),
              child: pw.Text(brl(m.valor), style: pw.TextStyle(font: f.monoBold, fontSize: 19, color: _stamp)),
            ),
          ),
        ),
        pw.SizedBox(height: 10),
        linha('Recebi do(a) Sr(a)', '${m.nome}    CPF ${m.cpf.isEmpty ? '—' : m.cpf}'),
        pw.SizedBox(height: 8),
        linha('A quantia de', '${extenso(m.valor)} (${brl(m.valor)})'),
        pw.SizedBox(height: 8),
        linha('Referente ao aluguel do imóvel que ocupa à', m.endereco.isEmpty ? '—' : m.endereco),
        pw.SizedBox(height: 8),
        linha('Mês de referência', '${meses[d.mes0]} de ${d.ano}    vencimento em ${ddmmaaaa(d.vencimento)}'),
        pw.Spacer(),
        pw.Center(
          child: pw.Column(
            children: [
              pw.Text('${limpaCidade(m.cidade)}, ${porExtensoData(d.emissao)}',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(font: f.mono, fontSize: 9.5, color: _ink)),
              ...assinatura,
            ],
          ),
        ),
      ],
    ),
  );

  return pw.Container(
    height: alturaRecibo,
    decoration: pw.BoxDecoration(color: _paper, border: pw.Border.all(color: _borda, width: 0.8)),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [stub, pw.Expanded(child: corpo)],
    ),
  );
}

/// Um recibo numa página do tamanho do talão (ótimo para imagem/WhatsApp e PDF avulso).
Future<Uint8List> pdfRecibo(ReciboDados d) async {
  final f = await _fontes();
  final doc = pw.Document(title: d.nomeArquivo, author: 'Talão de Aluguel');
  const margem = 4 * PdfPageFormat.mm;
  doc.addPage(pw.Page(
    pageFormat: const PdfPageFormat(larguraRecibo + 2 * margem, alturaRecibo + 2 * margem, marginAll: margem),
    build: (_) => _recibo(d, f),
  ));
  return doc.save();
}

/// Vários recibos em folhas A4 (2 por folha) — para imprimir o mês inteiro.
Future<Uint8List> pdfLote(List<ReciboDados> lista, {PdfPageFormat formato = PdfPageFormat.a4}) async {
  final f = await _fontes();
  final doc = pw.Document(title: 'Recibos', author: 'Talão de Aluguel');
  doc.addPage(pw.MultiPage(
    pageFormat: formato.copyWith(
      marginLeft: 10 * PdfPageFormat.mm,
      marginRight: 10 * PdfPageFormat.mm,
      marginTop: 8 * PdfPageFormat.mm,
      marginBottom: 8 * PdfPageFormat.mm,
    ),
    build: (_) => [
      for (final d in lista) ...[
        _recibo(d, f),
        pw.SizedBox(height: 6 * PdfPageFormat.mm),
      ],
    ],
  ));
  return doc.save();
}

/// Converte a 1ª página de um PDF em PNG.
Future<Uint8List> pngDoPdf(Uint8List pdf, {double dpi = 200}) async {
  await for (final page in Printing.raster(pdf, pages: const [0], dpi: dpi)) {
    return page.toPng();
  }
  throw StateError('PDF vazio');
}
