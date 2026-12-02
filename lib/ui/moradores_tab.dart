import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/morador.dart';
import '../state/app_state.dart';
import '../util/formatos.dart';
import 'theme.dart';

class MoradoresTab extends StatefulWidget {
  final AppState state;
  const MoradoresTab({super.key, required this.state});

  @override
  State<MoradoresTab> createState() => _MoradoresTabState();
}

class _MoradoresTabState extends State<MoradoresTab> with AutomaticKeepAliveClientMixin {
  AppState get s => widget.state;
  final _busca = TextEditingController();
  final Set<String> _abertos = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  List<Morador> get _filtrados {
    final q = semAcento(_busca.text.trim().toLowerCase());
    if (q.isEmpty) return s.moradores;
    return s.moradores
        .where((m) => semAcento('${m.nome} ${m.endereco} ${m.cpf} ${m.cidade}'.toLowerCase()).contains(q))
        .toList();
  }

  Future<void> _editar([Morador? m]) async {
    final ok = await showDialog<bool>(context: context, builder: (_) => MoradorDialog(state: s, morador: m));
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(m == null ? 'Morador cadastrado.' : 'Morador atualizado.')));
    }
  }

  Future<void> _excluir(Morador m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir morador'),
        content: Text('Excluir ${m.nome} do cadastro? A exclusão vale para todos os aparelhos.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir')),
        ],
      ),
    );
    if (ok == true) {
      await s.excluirMorador(m.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Morador excluído.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editar(),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Cadastrar'),
      ),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final lista = _filtrados;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                child: TextField(
                  controller: _busca,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Buscar por nome, endereço ou CPF',
                  ),
                ),
              ),
              Expanded(
                child: lista.isEmpty
                    ? const Center(
                        child: Text('Nenhum morador encontrado.', style: TextStyle(color: Cores.muted)),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 96),
                        itemCount: lista.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => _item(lista[i]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _item(Morador m) {
    final aberto = _abertos.contains(m.id);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() => aberto ? _abertos.remove(m.id) : _abertos.add(m.id)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(m.nome,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600, fontSize: 15, color: Colors.white)),
                            ),
                            if (m.dirty) ...[
                              const SizedBox(width: 6),
                              const Tooltip(
                                message: 'Aguardando sincronização',
                                child: Icon(Icons.cloud_upload_outlined, size: 16, color: Cores.alerta),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${m.endereco} — ${limpaCidade(m.cidade)}',
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF8D9297)),
                        ),
                      ],
                    ),
                  ),
                  Icon(aberto ? Icons.expand_less : Icons.expand_more, color: Cores.muted),
                ],
              ),
              if (aberto) ...[
                const Divider(height: 18, color: Cores.linha),
                _detalhe('Valor', brl(m.valor)),
                _detalhe('Vencimento', 'dia ${m.venc}'),
                _detalhe('CPF', m.cpf.isEmpty ? '—' : m.cpf),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _excluir(m),
                      icon: const Icon(Icons.delete_outline, size: 18, color: Cores.perigo),
                      label: const Text('Excluir', style: TextStyle(color: Cores.perigo)),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.icon(
                      onPressed: () => _editar(m),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Editar'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _detalhe(String rotulo, String valor) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(width: 92, child: Text(rotulo.toUpperCase(), style: rotuloStyle)),
            Expanded(
              child: Text(valor,
                  style: const TextStyle(fontFamily: 'CourierPrime', fontSize: 14, color: Colors.white)),
            ),
          ],
        ),
      );
}

class MoradorDialog extends StatefulWidget {
  final AppState state;
  final Morador? morador;
  const MoradorDialog({super.key, required this.state, this.morador});

  @override
  State<MoradorDialog> createState() => _MoradorDialogState();
}

class _MoradorDialogState extends State<MoradorDialog> {
  late final TextEditingController _nome, _cpf, _venc, _valor, _cidade, _end;
  String? _erro;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final m = widget.morador;
    final cidadePadrao = widget.state.moradores.isNotEmpty ? limpaCidade(widget.state.moradores.first.cidade) : '';
    _nome = TextEditingController(text: m?.nome ?? '');
    _cpf = TextEditingController(text: m?.cpf ?? '');
    _venc = TextEditingController(text: '${m?.venc ?? 10}');
    _valor = TextEditingController(text: m == null ? '' : valorEdicao(m.valor));
    _cidade = TextEditingController(text: m == null ? cidadePadrao : limpaCidade(m.cidade));
    _end = TextEditingController(text: m?.endereco ?? '');
  }

  @override
  void dispose() {
    for (final c in [_nome, _cpf, _venc, _valor, _cidade, _end]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    final nome = _nome.text.trim();
    if (nome.isEmpty) {
      setState(() => _erro = 'Informe o nome do morador.');
      return;
    }
    setState(() => _salvando = true);
    final venc = (int.tryParse(_venc.text) ?? 10).clamp(1, 31);
    await widget.state.salvarMorador(
      id: widget.morador?.id,
      nome: nome,
      cpf: mascaraCpf(_cpf.text),
      venc: venc,
      valor: parseValor(_valor.text),
      endereco: _end.text.trim(),
      cidade: limpaCidade(_cidade.text),
    );
    if (mounted) Navigator.pop(context, true);
  }

  Widget _campo(String rotulo, Widget campo) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(rotulo.toUpperCase(), style: rotuloStyle),
            ),
            campo,
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.morador == null ? 'Cadastrar morador' : 'Editar morador'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _campo('Nome', TextField(controller: _nome, textCapitalization: TextCapitalization.words)),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _campo(
                      'CPF',
                      TextField(
                        controller: _cpf,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: '000.000.000-00'),
                        inputFormatters: [_CpfFormatter()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: _campo(
                      'Vence dia',
                      TextField(
                        controller: _venc,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: _campo(
                      'Valor (R\$)',
                      TextField(
                        controller: _valor,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(hintText: '850,00'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _campo(
                      'Cidade',
                      TextField(controller: _cidade, decoration: const InputDecoration(hintText: 'Osasco-SP')),
                    ),
                  ),
                ],
              ),
              _campo(
                'Endereço',
                TextField(
                  controller: _end,
                  minLines: 2,
                  maxLines: 4,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(hintText: 'Rua ... nº ... Casa ...'),
                ),
              ),
              if (_erro != null) Text(_erro!, style: const TextStyle(color: Cores.perigo)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(onPressed: _salvando ? null : _salvar, child: const Text('Salvar')),
      ],
    );
  }
}

class _CpfFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final t = mascaraCpf(newValue.text);
    return TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
  }
}
