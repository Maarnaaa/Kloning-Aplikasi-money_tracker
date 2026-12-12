import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/app_database.dart';

class TransactionForm extends StatefulWidget {
  final Transaction? transaction;

  const TransactionForm({super.key, this.transaction});

  @override
  State<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<TransactionForm> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _amount = TextEditingController();

  int? _categoryId;
  DateTime? _date;
  List<Category> _categories = [];
  StreamSubscription<List<Category>>? _sub;

  @override
  void initState() {
    super.initState();
    final t = widget.transaction;
    if (t != null) {
      _description.text = t.description;
      _amount.text = t.amount.toString();
      _categoryId = t.categoryId;
      _date = t.date;
    }
    _sub = AppDatabase.instance.watchCategories().listen((cats) {
      if (mounted) setState(() => _categories = cats);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _description.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.transaction != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Ubah Transaksi' : 'Tambah Transaksi'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<int>(
                 initialValue: _categoryId,

                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  border: OutlineInputBorder(),
                ),
                hint: const Text('Pilih kategori'),
                items: _categories
                    .map(
                      (c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          '${c.name} (${c.type == 'income' ? 'Pemasukan' : 'Pengeluaran'})',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _categoryId = v),
                validator: (v) => v == null ? 'Silakan pilih kategori' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                decoration: const InputDecoration(
                  labelText: 'Keterangan',
                  hintText: 'mis. Makan siang, Gaji bulan ini',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Keterangan wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Nominal (Rp)',
                  prefixText: 'Rp ',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final angka = double.tryParse((v ?? '')
                      .replaceAll(',', '.')
                      .replaceAll(RegExp(r'[^0-9.]'), ''));
                  if (angka == null || angka <= 0) {
                    return 'Nominal harus berupa angka > 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: Colors.grey),
                  borderRadius: BorderRadius.circular(4),
                ),
                leading: const Icon(Icons.calendar_month_outlined),
                title: Text(
                  _date == null
                      ? 'Pilih tanggal'
                      : DateFormat('dd MMM yyyy').format(_date!),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setState(() => _date = picked);
                },
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _simpan,
                  icon: const Icon(Icons.save),
                  label:
                      Text(isEdit ? 'Perbarui Transaksi' : 'Simpan Transaksi'),
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(14)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) return;

    final amount = double.tryParse(_amount.text
            .replaceAll(',', '.')
            .replaceAll(RegExp(r'[^0-9.]'), '')) ??
        0;
    if (amount <= 0) return;
    final date = _date ?? DateTime.now();

    if (widget.transaction == null) {
      await AppDatabase.instance.insertTransaction(
        TransactionsCompanion.insert(
          categoryId: _categoryId!,
          description: _description.text.trim(),
          amount: amount,
          date: date,
        ),
      );
    } else {
      await AppDatabase.instance.updateTransaction(
        Transaction(
          id: widget.transaction!.id,
          categoryId: _categoryId!,
          description: _description.text.trim(),
          amount: amount,
          date: date,
        ),
      );
    }
    if (mounted) Navigator.pop(context);
  }
}
