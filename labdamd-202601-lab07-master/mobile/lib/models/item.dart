/// Modelo de Item usado no app e na integração com a API.
class Item {
  final int id;
  final String nome;
  final double preco;
  final String? categoria;

  Item({
    required this.id,
    required this.nome,
    required this.preco,
    this.categoria,
  });

  /// Cria uma instância a partir do JSON retornado pela API.
  factory Item.fromJson(Map<String, dynamic> json) {
    return Item(
      id: json['id'] as int,
      nome: json['nome'] as String,
      preco: (json['preco'] as num).toDouble(),
      categoria: json['categoria'] as String?,
    );
  }

  /// Converte para JSON para envio ao backend.
  Map<String, dynamic> toJson() {
    return {'id': id, 'nome': nome, 'preco': preco, 'categoria': categoria};
  }

  @override
  String toString() =>
      'Item(id: $id, nome: $nome, preco: $preco, categoria: $categoria)';
}
