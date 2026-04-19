import 'package:flutter/material.dart';
import '../models/item.dart';
import '../services/item_service.dart';
import '../widgets/item_card.dart';
import '../widgets/contador_widget.dart';

/// Tela principal de listagem e CRUD de itens.
class ListaItensScreen extends StatefulWidget {
  const ListaItensScreen({super.key});

  @override
  State<ListaItensScreen> createState() => _ListaItensScreenState();
}

class _ListaItensScreenState extends State<ListaItensScreen> {
  final ItemService _service = ItemService();

  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _precoController = TextEditingController();
  final TextEditingController _categoriaController = TextEditingController();

  Future<List<Item>>? _futureItens;

  @override
  void initState() {
    super.initState();
    _futureItens = _service.listarItens();
  }

  void _recarregarItens() {
    setState(() {
      _futureItens = _service.listarItens();
    });
  }

  void _abrirFormularioItem({Item? item}) {
    final bool isEdit = item != null;

    _nomeController.text = item?.nome ?? '';
    _precoController.text = item != null ? item.preco.toString() : '';
    _categoriaController.text = item?.categoria ?? '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEdit ? 'Editar item' : 'Criar novo item'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nomeController,
                decoration: const InputDecoration(
                  labelText: 'Nome *',
                  hintText: 'Ex: Mouse Logitech',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _precoController,
                decoration: const InputDecoration(
                  labelText: 'Preço *',
                  hintText: 'Ex: 199.90',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _categoriaController,
                decoration: const InputDecoration(
                  labelText: 'Categoria (opcional)',
                  hintText: 'Ex: perifericos',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _limparFormulario();
              Navigator.pop(context);
            },
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => _salvarItem(item: item),
            style: ElevatedButton.styleFrom(
              backgroundColor: isEdit ? Colors.blue : Colors.green,
            ),
            child: Text(isEdit ? 'Salvar' : 'Criar'),
          ),
        ],
      ),
    );
  }

  void _limparFormulario() {
    _nomeController.clear();
    _precoController.clear();
    _categoriaController.clear();
  }

  Future<void> _salvarItem({Item? item}) async {
    final bool isEdit = item != null;
    final nome = _nomeController.text.trim();
    final precoStr = _precoController.text.trim();
    final categoria = _categoriaController.text.trim();

    if (nome.isEmpty || precoStr.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nome e Preço são obrigatórios!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final preco = double.tryParse(precoStr.replaceAll(',', '.'));
    if (preco == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preço inválido. Use um valor numérico (ex.: 199.90).'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      if (isEdit) {
        await _service.atualizarItem(
          item.id,
          nome: nome,
          preco: preco,
          categoria: categoria.isNotEmpty ? categoria : 'geral',
        );
      } else {
        await _service.criarItem(
          nome: nome,
          preco: preco,
          categoria: categoria.isNotEmpty ? categoria : null,
        );
      }

      _limparFormulario();

      if (!mounted) return;

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEdit
                ? 'Item atualizado com sucesso!'
                : 'Item criado com sucesso!',
          ),
          backgroundColor: Colors.green,
        ),
      );

      _recarregarItens();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEdit ? 'Erro ao atualizar item.' : 'Erro ao criar item.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deletarItem(int id) async {
    try {
      await _service.deletarItem(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Item deletado com sucesso!'),
            backgroundColor: Colors.green,
          ),
        );
        _recarregarItens();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao deletar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lab 07 — Lista de Itens'),
        backgroundColor: Colors.blue,
        elevation: 2,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _recarregarItens,
            tooltip: 'Recarregar',
          ),
        ],
      ),
      body: Column(
        children: [
          const ContadorWidget(),

          Expanded(
            child: FutureBuilder<List<Item>>(
              future: _futureItens,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Carregando itens...'),
                      ],
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error, color: Colors.red, size: 48),
                        const SizedBox(height: 16),
                        Text(
                          'Erro ao carregar itens:\n${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.red),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _recarregarItens,
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('Nenhum item disponível'));
                }

                final itens = snapshot.data!;
                return ListView.builder(
                  itemCount: itens.length,
                  itemBuilder: (context, index) {
                    final item = itens[index];
                    return ItemCard(
                      item: item,
                      onDelete: () => _deletarItem(item.id),
                      onEdit: () => _abrirFormularioItem(item: item),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _abrirFormularioItem(),
        tooltip: 'Criar novo item',
        child: const Icon(Icons.add),
      ),
    );
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _precoController.dispose();
    _categoriaController.dispose();
    super.dispose();
  }
}
