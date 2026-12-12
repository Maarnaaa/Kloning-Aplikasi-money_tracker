import 'package:flutter/material.dart';

import '../data/app_database.dart';

class CategoryPage extends StatefulWidget {
  const CategoryPage({super.key});

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kategori')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Kategori'),
      ),
      body: StreamBuilder<List<Category>>(
        stream: AppDatabase.instance.watchCategories(),
        builder: (context, snapshot) {
          final cats = snapshot.data ?? [];
          if (cats.isEmpty) {
            return const Center(
              child: Text('Belum ada kategori. Tekan tombol +.'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: cats.length,
            itemBuilder: (context, index) {
              final c = cats[index];
              final masuk = c.type == 'income';
              final warna = masuk ? Colors.green : Colors.red;
              return Card(
                child: ListTile(
                  leading: Icon(
                    masuk ? Icons.arrow_upward : Icons.arrow_downward,
                    color: warna,
                  ),
                  title: Text(c.name),
                  subtitle: Text(masuk ? 'Pemasukan' : 'Pengeluaran'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () => _hapusKategori(c),
                  ),
                  onTap: () => _openForm(existing: c),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _openForm({Category? existing}) async {
    final nameController = TextEditingController(text: existing?.name);
    String type = existing?.type ?? 'expense';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existing == null ? 'Tambah Kategori' : 'Ubah Kategori',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama kategori',
                  hintText: 'mis. Makanan, Transportasi, Gaji',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: type,

                decoration: const InputDecoration(
                  labelText: 'Jenis',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'expense', child: Text('Pengeluaran')),
                  DropdownMenuItem(value: 'income', child: Text('Pemasukan')),
                ],
                onChanged: (v) => setSheetState(() => type = v!),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final name = nameController.text.trim();
                    if (name.isEmpty) return;
                    if (existing == null) {
                      await AppDatabase.instance.insertCategory(
                        CategoriesCompanion.insert(name: name, type: type),
                      );
                    } else {
                      await AppDatabase.instance.updateCategory(
                        Category(id: existing.id, name: name, type: type),
                      );
                    }
                    if (mounted) Navigator.pop(context);
                  },
                  icon: const Icon(Icons.save),
                  label: Text(existing == null ? 'Simpan' : 'Perbarui'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _hapusKategori(Category c) async {
    final allTx = await AppDatabase.instance.getAllTransactions();
    final dipakai = allTx.where((t) => t.categoryId == c.id).length;
    if (dipakai > 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('"${c.name}" dipakai $dipakai transaksi, tidak bisa dihapus.')),
        );
      }
      return;
    }

    final konfirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus kategori?'),
        content: Text('"${c.name}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (konfirm == true) {
      await AppDatabase.instance.deleteCategory(c.id);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Kategori dihapus')));
      }
    }
  }
}
