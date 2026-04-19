import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/item.dart';
import '../core/injection/backend_host_resolver.dart';

/// Encapsula a comunicação HTTP com a API de itens.
class ItemService {
  ItemService({BackendHostResolver? hostResolver})
    : _hostResolver = hostResolver ?? const PlatformBackendHostResolver();

  final BackendHostResolver _hostResolver;

  String get _baseUrl => _hostResolver.resolveBaseUrl();

  /// GET /health
  Future<bool> verificarSaude() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/health'));
      return response.statusCode == 200;
    } catch (e) {
      print('Erro ao verificar saúde do servidor: $e');
      return false;
    }
  }

  /// GET /itens?categoria=<opcional>
  Future<List<Item>> listarItens({String? categoria}) async {
    try {
      String url = '$_baseUrl/itens';
      if (categoria != null) {
        url += '?categoria=$categoria';
      }

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = jsonDecode(response.body);
        return jsonList
            .map((json) => Item.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception('Erro ao listar itens: HTTP ${response.statusCode}');
      }
    } catch (e) {
      print('Exceção ao listar itens: $e');
      rethrow;
    }
  }

  /// GET /itens/<id>
  Future<Item> buscarItemPorId(int id) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/itens/$id'));

      if (response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        return Item.fromJson(json);
      } else if (response.statusCode == 404) {
        throw Exception('Item com id=$id não encontrado (HTTP 404)');
      } else {
        throw Exception('Erro ao buscar item: HTTP ${response.statusCode}');
      }
    } catch (e) {
      print('Exceção ao buscar item $id: $e');
      rethrow;
    }
  }

  /// POST /itens
  Future<Item> criarItem({
    required String nome,
    required double preco,
    String? categoria,
  }) async {
    try {
      final payload = {
        'nome': nome,
        'preco': preco,
        if (categoria != null) 'categoria': categoria,
      };

      final response = await http.post(
        Uri.parse('$_baseUrl/itens'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        return Item.fromJson(json);
      } else if (response.statusCode == 400) {
        throw Exception('Payload inválido (HTTP 400): ${response.body}');
      } else {
        throw Exception('Erro ao criar item: HTTP ${response.statusCode}');
      }
    } catch (e) {
      print('Exceção ao criar item: $e');
      rethrow;
    }
  }

  /// PUT /itens/<id>
  Future<Item> atualizarItem(
    int id, {
    String? nome,
    double? preco,
    String? categoria,
  }) async {
    try {
      final payload = <String, dynamic>{};
      if (nome != null) payload['nome'] = nome;
      if (preco != null) payload['preco'] = preco;
      if (categoria != null) payload['categoria'] = categoria;

      final response = await http.put(
        Uri.parse('$_baseUrl/itens/$id'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        return Item.fromJson(json);
      } else if (response.statusCode == 404) {
        throw Exception('Item com id=$id não encontrado (HTTP 404)');
      } else {
        throw Exception('Erro ao atualizar item: HTTP ${response.statusCode}');
      }
    } catch (e) {
      print('Exceção ao atualizar item $id: $e');
      rethrow;
    }
  }

  /// DELETE /itens/<id>
  Future<void> deletarItem(int id) async {
    try {
      final response = await http.delete(Uri.parse('$_baseUrl/itens/$id'));

      if (response.statusCode != 200 && response.statusCode != 204) {
        if (response.statusCode == 404) {
          throw Exception('Item com id=$id não encontrado (HTTP 404)');
        } else {
          throw Exception('Erro ao deletar item: HTTP ${response.statusCode}');
        }
      }
    } catch (e) {
      print('Exceção ao deletar item $id: $e');
      rethrow;
    }
  }
}
