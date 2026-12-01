const meses = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
  'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
];
const mes3 = ['JAN', 'FEV', 'MAR', 'ABR', 'MAI', 'JUN', 'JUL', 'AGO', 'SET', 'OUT', 'NOV', 'DEZ'];
const _diasSemana = ['segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira', 'sexta-feira', 'sábado', 'domingo'];

String capitalizar(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// R$ 1.100,00
String brl(num v) {
  final neg = v < 0;
  final cents = (v.abs() * 100).round();
  final inteiro = cents ~/ 100;
  final dec = (cents % 100).toString().padLeft(2, '0');
  final s = inteiro.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${neg ? '-' : ''}R\$ $buf,$dec';
}

/// 850.0 -> "850,00" (para o campo de edição)
String valorEdicao(num v) => brl(v).replaceFirst('R\$ ', '');

double parseValor(String s) {
  var t = s.replaceAll(RegExp(r'[^\d,.\-]'), '');
  if (t.contains(',')) t = t.replaceAll('.', '').replaceAll(',', '.');
  return double.tryParse(t) ?? 0;
}

String mascaraCpf(String s) {
  final d = s.replaceAll(RegExp(r'\D'), '');
  final x = d.length > 11 ? d.substring(0, 11) : d;
  final b = StringBuffer();
  for (var i = 0; i < x.length; i++) {
    if (i == 3 || i == 6) b.write('.');
    if (i == 9) b.write('-');
    b.write(x[i]);
  }
  return b.toString();
}

String limpaCidade(String c) => c.trim().replaceAll(RegExp(r'[,\s]+$'), '');

// ---------------- valor por extenso ----------------
const _uni = ['', 'um', 'dois', 'três', 'quatro', 'cinco', 'seis', 'sete', 'oito', 'nove', 'dez', 'onze', 'doze', 'treze', 'quatorze', 'quinze', 'dezesseis', 'dezessete', 'dezoito', 'dezenove'];
const _dez = ['', '', 'vinte', 'trinta', 'quarenta', 'cinquenta', 'sessenta', 'setenta', 'oitenta', 'noventa'];
const _cen = ['', 'cento', 'duzentos', 'trezentos', 'quatrocentos', 'quinhentos', 'seiscentos', 'setecentos', 'oitocentos', 'novecentos'];

String _tri(int n) {
  if (n == 100) return 'cem';
  final c = n ~/ 100, r = n % 100;
  final p = <String>[];
  if (c > 0) p.add(_cen[c]);
  if (r > 0 && r < 20) {
    p.add(_uni[r]);
  } else if (r >= 20) {
    final d = r ~/ 10, u = r % 10;
    p.add(_dez[d] + (u > 0 ? ' e ${_uni[u]}' : ''));
  }
  return p.join(' e ');
}

String _inteiroExtenso(int n) {
  if (n == 0) return 'zero';
  final mi = n ~/ 1000000, mil = (n % 1000000) ~/ 1000, res = n % 1000;
  final g = <String>[];
  if (mi > 0) g.add(_tri(mi) + (mi == 1 ? ' milhão' : ' milhões'));
  if (mil > 0) g.add(mil == 1 ? 'mil' : '${_tri(mil)} mil');
  if (res > 0) g.add(_tri(res));
  if (g.length == 1) return g.first;
  final ult = g.removeLast();
  final junta = res > 0 && (res < 100 || res % 100 == 0) ? ' e ' : ', ';
  return g.join(', ') + junta + ult;
}

String extenso(num valor) {
  final totalCents = (valor * 100).round();
  final i = totalCents ~/ 100, c = totalCents % 100;
  final p = <String>[];
  if (i > 0) p.add(_inteiroExtenso(i) + (i == 1 ? ' real' : ' reais'));
  if (c > 0) p.add(_inteiroExtenso(c) + (c == 1 ? ' centavo' : ' centavos'));
  return p.isEmpty ? 'zero real' : p.join(' e ');
}

// ---------------- datas ----------------
DateTime dataVencimento(int dia, int mes0, int ano) {
  final ultimo = DateTime(ano, mes0 + 2, 0).day;
  final d = dia < 1 ? 1 : (dia > ultimo ? ultimo : dia);
  return DateTime(ano, mes0 + 1, d);
}

String ddmmaaaa(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// "segunda-feira, 1 de dezembro de 2026"
String porExtensoData(DateTime d) =>
    '${_diasSemana[d.weekday - 1]}, ${d.day} de ${meses[d.month - 1]} de ${d.year}';

String semAcento(String s) {
  const de = 'ÀÁÂÃÄÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜàáâãäçèéêëìíîïñòóôõöùúûü';
  const para = 'AAAAACEEEEIIIINOOOOOUUUUaaaaaceeeeiiiinooooouuuu';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = de.indexOf(ch);
    b.write(i >= 0 ? para[i] : ch);
  }
  return b.toString();
}
