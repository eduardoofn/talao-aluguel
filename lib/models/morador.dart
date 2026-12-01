class Morador {
  final String id;
  String nome;
  String cpf;
  int venc;
  double valor;
  String endereco;
  String cidade;
  DateTime updatedAt;
  bool deleted;
  bool dirty;

  Morador({
    required this.id,
    required this.nome,
    this.cpf = '',
    this.venc = 10,
    this.valor = 0,
    this.endereco = '',
    this.cidade = '',
    required this.updatedAt,
    this.deleted = false,
    this.dirty = false,
  });

  static double _num(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  static int _int(dynamic v, [int padrao = 10]) {
    if (v == null) return padrao;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? padrao;
  }

  static bool _bool(dynamic v) => v == true || v == 1 || v == '1' || v == 'true';

  // ---------- SQLite ----------
  factory Morador.fromDb(Map<String, Object?> r) => Morador(
        id: r['id'] as String,
        nome: (r['nome'] ?? '') as String,
        cpf: (r['cpf'] ?? '') as String,
        venc: _int(r['venc']),
        valor: _num(r['valor']),
        endereco: (r['endereco'] ?? '') as String,
        cidade: (r['cidade'] ?? '') as String,
        updatedAt: DateTime.parse(r['updated_at'] as String),
        deleted: _bool(r['deleted']),
        dirty: _bool(r['dirty']),
      );

  Map<String, Object?> toDb() => {
        'id': id,
        'nome': nome,
        'cpf': cpf,
        'venc': venc,
        'valor': valor,
        'endereco': endereco,
        'cidade': cidade,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'deleted': deleted ? 1 : 0,
        'dirty': dirty ? 1 : 0,
      };

  // ---------- Supabase ----------
  factory Morador.fromRemote(Map<String, dynamic> r) => Morador(
        id: r['id'].toString(),
        nome: (r['nome'] ?? '').toString(),
        cpf: (r['cpf'] ?? '').toString(),
        venc: _int(r['venc']),
        valor: _num(r['valor']),
        endereco: (r['endereco'] ?? '').toString(),
        cidade: (r['cidade'] ?? '').toString(),
        updatedAt: DateTime.parse(r['updated_at'].toString()),
        deleted: _bool(r['deleted']),
        dirty: false,
      );

  Map<String, dynamic> toRemote() => {
        'id': id,
        'nome': nome,
        'cpf': cpf,
        'venc': venc,
        'valor': valor,
        'endereco': endereco,
        'cidade': cidade,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'deleted': deleted,
      };

  Map<String, dynamic> toJson() => toRemote();
}
