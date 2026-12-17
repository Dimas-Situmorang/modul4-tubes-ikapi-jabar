import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../model/store_model.dart';
import '../models/book.dart';
import '../navigation/app_routes.dart';

class BerandaPage extends StatelessWidget {
  const BerandaPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xfff5f6ff),
          borderRadius: BorderRadius.circular(22),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bacaan digital pilihan',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text('Katalog contoh penerbit anggota IKAPI Jawa Barat.'),
            SizedBox(height: 8),
            Text(
              'DATA CONTOH',
              style: TextStyle(
                fontSize: 10,
                color: Color(0xff673de6),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Consumer<IkapiStoreModel>(
        builder: (context, m, _) => Card(
          child: ListTile(
            leading: const Icon(
              Icons.receipt_long_outlined,
              color: Color(0xff673de6),
            ),
            title: Text('${m.totalOrders} pesanan tercatat'),
            subtitle: Text('Nilai contoh ${rupiah(m.totalValue)}'),
          ),
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Buku Rekomendasi',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
      ...demoBooks.take(3).map((book) => _BookTile(book: book)),
    ],
  );
}

class KatalogPage extends StatelessWidget {
  const KatalogPage({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Katalog Buku Digital',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const TabBar(
          tabs: [
            Tab(text: 'Semua'),
            Tab(text: 'Sastra'),
            Tab(text: 'Pendidikan'),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [
              _BookList(demoBooks),
              _BookList(
                demoBooks.where((b) => b.category == 'Sastra').toList(),
              ),
              _BookList(
                demoBooks.where((b) => b.category == 'Pendidikan').toList(),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _BookList extends StatelessWidget {
  const _BookList(this.books);
  final List<Book> books;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(12),
    children: books.map((book) => _BookTile(book: book)).toList(),
  );
}

class _BookTile extends StatelessWidget {
  const _BookTile({required this.book});
  final Book book;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.all(8),
      leading: SizedBox(width: 52, child: BookCover(book: book)),
      title: Text(
        book.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text('${book.author}\n${rupiah(book.price)}'),
      isThreeLine: true,
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          Navigator.pushNamed(context, AppRoutes.detail, arguments: book),
    ),
  );
}

class DetailBukuPage extends StatelessWidget {
  const DetailBukuPage({super.key, required this.book});
  final Book book;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail Buku')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: SizedBox(width: 170, child: BookCover(book: book)),
        ),
        const SizedBox(height: 16),
        Text(
          book.title,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        Text('${book.author} • ${book.publisher}'),
        const SizedBox(height: 14),
        Text(book.summary),
        const SizedBox(height: 12),
        Text(
          rupiah(book.price),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () =>
              Navigator.pushNamed(context, AppRoutes.checkout, arguments: book),
          icon: const Icon(Icons.shopping_bag_outlined),
          label: const Text('Beli Lisensi Digital'),
        ),
      ],
    ),
  );
}

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key, required this.book});
  final Book book;
  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final nama = TextEditingController(text: 'Pembaca Contoh');
  final email = TextEditingController(text: 'pembaca@example.com');
  bool consent = false, loading = false;
  String payment = 'Transfer Bank';
  @override
  void dispose() {
    nama.dispose();
    email.dispose();
    super.dispose();
  }

  bool get valid =>
      nama.text.trim().isNotEmpty && email.text.contains('@') && consent;
  Future<void> submit() async {
    if (!valid) return;
    setState(() => loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    context.read<IkapiStoreModel>().addOrder(
      PurchaseOrder(
        id: 'IK-${DateTime.now().millisecondsSinceEpoch}',
        book: widget.book,
        buyer: nama.text.trim(),
        email: email.text.trim(),
        payment: payment,
      ),
    );
    Navigator.pop(context, 'Pesanan ${widget.book.title} berhasil dicatat.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Formulir Pesanan')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(
          widget.book.title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
        ),
        Text(rupiah(widget.book.price)),
        const SizedBox(height: 4),
        const Text(
          'Data contoh; nama dan email dapat diubah.',
          style: TextStyle(color: Color(0xff62636b), fontSize: 12),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: nama,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Nama lengkap',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: email,
          onChanged: (_) => setState(() {}),
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email',
            border: OutlineInputBorder(),
          ),
        ),
        if (email.text.isNotEmpty && !email.text.contains('@'))
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Email harus mengandung @',
              style: TextStyle(color: Colors.red),
            ),
          ),
        CheckboxListTile(
          value: consent,
          onChanged: (v) => setState(() => consent = v ?? false),
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Saya menyetujui pemrosesan data untuk pesanan ini',
          ),
        ),
        const Text(
          'Metode pembayaran',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        ...['Transfer Bank', 'E-Wallet'].map(
          (value) => RadioListTile<String>(
            contentPadding: EdgeInsets.zero,
            title: Text(value),
            value: value,
            groupValue: payment,
            onChanged: (v) => setState(() => payment = v ?? payment),
          ),
        ),
        FilledButton.icon(
          onPressed: valid && !loading ? submit : null,
          icon: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check),
          label: Text(loading ? 'Mencatat pesanan...' : 'Konfirmasi Pesanan'),
        ),
      ],
    ),
  );
}

class PesananPage extends StatelessWidget {
  const PesananPage({super.key});
  @override
  Widget build(BuildContext context) => Consumer<IkapiStoreModel>(
    builder: (context, m, _) => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Pesanan Saya',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        Text('Total pesanan: ${m.totalOrders}'),
        if (m.orders.isEmpty)
          const Card(
            child: ListTile(
              title: Text('Belum ada pesanan'),
              subtitle: Text(
                'Pilih buku dari katalog untuk membuat pesanan contoh.',
              ),
            ),
          ),
        ...m.orders.map(
          (order) => GestureDetector(
            onTap: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(order.book.title),
                content: Text(
                  '${order.buyer}\n${order.email}\n${order.payment}',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            ),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(order.book.title),
                subtitle: Text('${order.buyer} • ${order.payment}'),
                trailing: Text(rupiah(order.book.price)),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class StatistikPage extends StatelessWidget {
  const StatistikPage({super.key});

  @override
  Widget build(BuildContext context) {
    final counts = context.watch<IkapiStoreModel>().ordersByCategory;
    final labels = counts.keys.toList();
    final maxCount = counts.values.fold<int>(0, (a, b) => a > b ? a : b);
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Statistik Pesanan',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const Text('Jumlah pesanan contoh per kategori'),
        const SizedBox(height: 18),
        SizedBox(
          height: 260,
          child: BarChart(
            BarChartData(
              maxY: (maxCount + 2).toDouble(),
              barGroups: List.generate(
                labels.length,
                (index) => BarChartGroupData(
                  x: index,
                  barRods: [
                    BarChartRodData(
                      toY: counts[labels[index]]!.toDouble(),
                      width: 25,
                      color: const Color(0xff673de6),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ...labels.map(
          (name) => ListTile(
            title: Text(name),
            trailing: Text(counts[name].toString()),
          ),
        ),
      ],
    );
  }
}

class InformasiPage extends StatelessWidget {
  const InformasiPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tentang IKAPI')),
    body: const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'IKAPI Jawa Barat membantu menghubungkan penerbit dengan pembaca. Katalog pada aplikasi ini berisi data demonstrasi.',
        ),
      ),
    ),
  );
}

class RuteTidakDikenal extends StatelessWidget {
  const RuteTidakDikenal({super.key, required this.nama});
  final String nama;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Halaman tidak ditemukan')),
    body: Center(child: Text('Rute $nama tidak tersedia.')),
  );
}
