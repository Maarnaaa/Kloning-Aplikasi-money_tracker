import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/app_database.dart';
import 'category_page.dart';
import 'transaction_form.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _rupiah = NumberFormat.currency(
    locale: 'id',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  final _tanggalFormat = DateFormat('dd MMM yyyy');

  StreamSubscription<List<Category>>? _catSub;
  Map<int, Category> _cats = {};

  @override
  void initState() {
    super.initState();
    _catSub = AppDatabase.instance.watchCategories().listen((cats) {
      if (mounted) {
        setState(() => _cats = {for (final c in cats) c.id: c});
      }
    });
  }

  @override
  void dispose() {
    _catSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Money Tracker'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Kelola Kategori',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CategoryPage()),
            ),
            icon: const Icon(Icons.category_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TransactionForm()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Transaksi'),
      ),
      body: StreamBuilder<List<Transaction>>(
        stream: AppDatabase.instance.watchTransactions(),
        builder: (context, snapshot) {
          final txs = snapshot.data ?? [];

          double pemasukan = 0;
          double pengeluaran = 0;
          for (final t in txs) {
            final cat = _cats[t.categoryId];
            if (cat?.type == 'income') {
              pemasukan += t.amount;
            } else {
              pengeluaran += t.amount;
            }
          }
          final saldo = pemasukan - pengeluaran;
          final sorted = [...txs]..sort((a, b) => b.date.compareTo(a.date));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _saldoCard(saldo),
              const SizedBox(height: 12),
              Row(
                children: [
                  _ringkasanCard(
                    title: 'Pemasukan',
                    nilai: pemasukan,
                    warna: Colors.green,
                    icon: Icons.arrow_upward,
                  ),
                  const SizedBox(width: 12),
                  _ringkasanCard(
                    title: 'Pengeluaran',
                    nilai: pengeluaran,
                    warna: Colors.red,
                    icon: Icons.arrow_downward,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Transaksi Terbaru',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (sorted.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text('Belum ada transaksi. Tekan tombol + untuk menambah.'),
                  ),
                )
              else
                ...sorted.map(_transactionItem),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
    );
  }

  Widget _saldoCard(double saldo) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.green.shade600,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Saldo Anda', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          Text(
            _rupiah.format(saldo),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ringkasanCard({
    required String title,
    required double nilai,
    required Color warna,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: warna.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: warna.withOpacity(0.15),
              child: Icon(icon, color: warna, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  Text(
                    _rupiah.format(nilai),
                    style: TextStyle(fontWeight: FontWeight.bold, color: warna),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _transactionItem(Transaction t) {
    final cat = _cats[t.categoryId];
    final masuk = cat?.type == 'income';
    final warna = masuk ? Colors.green : Colors.red;

    return Card(
      elevation: 0.5,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: warna.withOpacity(0.12),
          child: Icon(
            masuk ? Icons.arrow_upward : Icons.arrow_downward,
            color: warna,
          ),
        ),
        title: Text(t.description, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${cat?.name ?? '-'} • ${_tanggalFormat.format(t.date)}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${masuk ? '+' : '-'} ${_rupiah.format(t.amount)}',
              style: TextStyle(color: warna, fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: () => _hapusTransaksi(t),
            ),
          ],
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TransactionForm(transaction: t)),
        ),
      ),
    );
  }

  Future<void> _hapusTransaksi(Transaction t) async {
    final konfirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: Text('"${t.description}" akan dihapus permanen.'),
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
      await AppDatabase.instance.deleteTransaction(t.id);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Transaksi dihapus')));
      }
    }
  }
}
