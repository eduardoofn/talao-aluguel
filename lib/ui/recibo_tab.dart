import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../models/morador.dart';
import '../recibo/recibo_pdf.dart';
import '../state/app_state.dart';
import '../util/formatos.dart';
import 'theme.dart';

class ReciboTab extends StatefulWidget {
  final AppState state;
  const ReciboTab({super.key, required this.state});

  @override
  State<ReciboTab> createState() => _ReciboTabState();
}

class _ReciboTabState extends State<ReciboTab> with AutomaticKeepAliveClientMixin {
  AppState get s => widget.state;

  String? _moradorId;
  late int _mes0;
  late int _ano;
  late DateTime _emissao;
  late final TextEditingController _recebedor;
  late final TextEditingController _anoCtrl;

  Uint8List? _png;
  int _geracao = 0;
  Timer? _deb;
  bool _ocupado = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final hoje = DateTime.now();
    _mes0 = hoje.month - 1;
    _ano = hoje.year;
    _emissao = hoje;
    _recebedor = TextEditingController(text: s.recebedor);
    _anoCtrl = TextEditingController(text: '$_ano');
    _ajustarSelecao();
    s.addListener(_onState);
    _agendarPreview();
  }

  @override
  void dispose() {
    s.removeListener(_onState);
    _deb?.cancel();
    _recebedor.dispose();
    _anoCtrl.dispose();
    super.dispose();
  }

  void _ajustarSelecao() {
    if (s.moradores.isEmpty) {
      _moradorId = null;
    } else if (_moradorId == null || !s.moradores.any((m) => m.id == _moradorId)) {
      _moradorId = s.moradores.first.id;
    }
  }

  void _onState() {
    _ajustarSelecao();
    if (mounted) setState(() {});
    _agendarPreview();
  }

  Morador? get _morador {
    for (final m in s.moradores) {
      if (m.id == _moradorId) return m;
    }
    return null;
  }

  ReciboDados _dados(Morador m) => ReciboDados(
        m: m,
        mes0: _mes0,
        ano: _ano,
        emissao: _emissao,
        recebedor: _recebedor.text.trim(),
        assinatura: s.assinatura,
      );

  void _agendarPreview() {
    _deb?.cancel();
    _deb = Timer(const Duration(milliseconds: 250), _gerarPreview);
  }

  Future<void> _gerarPreview() async {
    final m = _morador;
    final g = ++_geracao;
    if (m == null) {
      if (mounted) setState(() => _png = null);
      return;
    }
    try {
      final pdf = await pdfRecibo(_dados(m));
      final png = await pngDoPdf(pdf, dpi: 160);
      if (mounted && g == _geracao) setState(() => _png = png);
    } catch (e) {
      debugPrint('preview: $e');
    }
  }

  void _snack(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _acao(Future<void> Function() f) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      await f();
    } catch (e) {
      _snack('Não deu certo: $e');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _compartilharImagem() => _acao(() async {
        final m = _morador;
        if (m == null) return;
        final d = _dados(m);
        final png = await pngDoPdf(await pdfRecibo(d), dpi: 220);
        final dir = await getTemporaryDirectory();
        final f = File('${dir.path}/${d.nomeArquivo}.png');
        await f.writeAsBytes(png);
        await Share.shareXFiles([XFile(f.path, mimeType: 'image/png')]);
      });

  Future<void> _compartilharPdf() => _acao(() async {
        final m = _morador;
        if (m == null) return;
        final d = _dados(m);
        await Printing.sharePdf(bytes: await pdfRecibo(d), filename: '${d.nomeArquivo}.pdf');
      });

  Future<void> _imprimir() => _acao(() async {
        final m = _morador;
        if (m == null) return;
        final d = _dados(m);
        await Printing.layoutPdf(name: d.nomeArquivo, onLayout: (fmt) => pdfLote([d], formato: fmt));
      });

  Future<void> _imprimirTodos() => _acao(() async {
        if (s.moradores.isEmpty) return;
        final lista = s.moradores.map(_dados).toList();
        final nome = 'Recibos-${(_mes0 + 1).toString().padLeft(2, '0')}-$_ano';
        await Printing.layoutPdf(name: nome, onLayout: (fmt) => pdfLote(lista, formato: fmt));
      });

  Future<void> _copiar() async {
    final m = _morador;
    if (m == null) return;
    await Clipboard.setData(ClipboardData(text: _dados(m).texto));
    _snack('Texto copiado.');
  }

  Future<void> _escolherData() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _emissao,
      firstDate: DateTime(2020),
      lastDate: DateTime(2099),
    );
    if (d != null) {
      setState(() => _emissao = d);
      _agendarPreview();
    }
  }

  Widget _rotulo(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(t.toUpperCase(), style: rotuloStyle),
      );

  Widget _dropdown<T>({
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    String? hint,
  }) =>
      InputDecorator(
        decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4)),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            isDense: false,
            dropdownColor: Cores.graphite2,
            hint: hint == null ? null : Text(hint),
            items: items,
            onChanged: onChanged,
          ),
        ),
      );

  Widget _formulario() {
    final m = _morador;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _rotulo('Morador'),
            _dropdown<String>(
              value: m?.id,
              hint: 'Nenhum morador',
              items: [
                for (final x in s.moradores)
                  DropdownMenuItem(
                    value: x.id,
                    child: Text('${x.nome} — ${x.endereco}', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) {
                setState(() => _moradorId = v);
                _agendarPreview();
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _rotulo('Mês'),
                      _dropdown<int>(
                        value: _mes0,
                        items: [
                          for (var i = 0; i < 12; i++)
                            DropdownMenuItem(value: i, child: Text(capitalizar(meses[i]))),
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() => _mes0 = v);
                          _agendarPreview();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _rotulo('Ano'),
                      TextField(
                        controller: _anoCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                        onChanged: (v) {
                          final a = int.tryParse(v);
                          if (a != null && a >= 2000 && a <= 2099) {
                            _ano = a;
                            _agendarPreview();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _rotulo('Data de emissão'),
            InkWell(
              onTap: _escolherData,
              borderRadius: BorderRadius.circular(8),
              child: InputDecorator(
                decoration: const InputDecoration(suffixIcon: Icon(Icons.calendar_today, size: 18)),
                child: Text(ddmmaaaa(_emissao)),
              ),
            ),
            const SizedBox(height: 14),
            _rotulo('Quem recebe (assinatura)'),
            TextField(
              controller: _recebedor,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Nome do locador'),
              onChanged: (v) {
                s.setRecebedor(v.trim());
                _agendarPreview();
              },
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: s.assinatura,
              title: const Text('Mostrar linha de assinatura', style: TextStyle(fontSize: 14)),
              onChanged: (v) {
                s.setAssinatura(v);
                _agendarPreview();
              },
            ),
            const SizedBox(height: 6),
            FilledButton.icon(
              onPressed: m == null || _ocupado ? null : _compartilharImagem,
              icon: const Icon(Icons.image_outlined),
              label: const Text('Enviar imagem (WhatsApp)'),
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: m == null || _ocupado ? null : _compartilharPdf,
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Enviar PDF'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: m == null || _ocupado ? null : _imprimir,
                    icon: const Icon(Icons.print_outlined, size: 18),
                    label: const Text('Imprimir'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: m == null ? null : _copiar,
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Copiar texto'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: s.moradores.isEmpty || _ocupado ? null : _imprimirTodos,
                    icon: const Icon(Icons.library_books_outlined, size: 18),
                    label: const Text('Todos do mês'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Para arquivar, use Imprimir e escolha "Salvar como PDF".',
              style: TextStyle(color: Cores.muted, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _preview() {
    if (s.moradores.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          border: Border.all(color: Cores.linha),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text(
          'Nenhum morador ainda. Se acabou de entrar, aguarde a sincronização — ou cadastre na aba Moradores.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Cores.muted),
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: AspectRatio(
          aspectRatio: 178 / 138,
          child: Container(
            decoration: const BoxDecoration(
              boxShadow: [BoxShadow(color: Color(0x59000000), blurRadius: 30, offset: Offset(0, 14))],
            ),
            child: _png == null
                ? const Center(child: CircularProgressIndicator())
                : Image.memory(_png!, gaplessPlayback: true, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= 820) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 360,
              child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: _formulario()),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(8, 16, 20, 16),
                child: _preview(),
              ),
            ),
          ],
        );
      }
      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _preview(),
          const SizedBox(height: 16),
          _formulario(),
        ],
      );
    });
  }
}
