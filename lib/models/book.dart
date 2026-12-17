import 'package:flutter/material.dart';

class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.publisher,
    required this.category,
    required this.price,
    required this.summary,
    required this.colorValue,
  });
  final String id, title, author, publisher, category, summary;
  final int price, colorValue;
  Color get color => Color(colorValue);
}

const demoBooks = <Book>[
  Book(
    id: 'b01',
    title: 'Kisah di Balik Parahyangan',
    author: 'Nadia Pratama',
    publisher: 'Pustaka Pasundan',
    category: 'Sastra',
    price: 45000,
    summary: 'Kumpulan cerita tentang keluarga, perjalanan, dan kehidupan di Jawa Barat.',
    colorValue: 0xff6b4ea0,
  ),
  Book(
    id: 'b02',
    title: 'Merawat Kata',
    author: 'R. Hidayat',
    publisher: 'Aksara Rakyat',
    category: 'Sastra',
    price: 52000,
    summary: 'Catatan ringan tentang bahasa, membaca, dan kebiasaan menulis.',
    colorValue: 0xffb85e45,
  ),
  Book(
    id: 'b03',
    title: 'Belajar dari Alam',
    author: 'Maya Lestari',
    publisher: 'Pustaka Pasundan',
    category: 'Pendidikan',
    price: 39000,
    summary:
        'Bacaan pengantar untuk mengenali lingkungan sekitar dan menjaga alam.',
    colorValue: 0xff357a70,
  ),
  Book(
    id: 'b04',
    title: 'Ruang Kelas Terbuka',
    author: 'Dedi Firmansyah',
    publisher: 'Cakrawala Edukasi',
    category: 'Pendidikan',
    price: 58000,
    summary: 'Gagasan pembelajaran yang dekat dengan warga dan komunitas.',
    colorValue: 0xff476e9a,
  ),
  Book(
    id: 'b05',
    title: 'Usaha Kecil, Langkah Besar',
    author: 'Sinta Rahma',
    publisher: 'Penerbit Warga',
    category: 'Bisnis',
    price: 49000,
    summary: 'Panduan dasar untuk mengelola usaha kecil secara bertahap.',
    colorValue: 0xffb28a35,
  ),
  Book(
    id: 'b06',
    title: 'Warisan Rasa Sunda',
    author: 'Asep Kurnia',
    publisher: 'Aksara Rakyat',
    category: 'Budaya',
    price: 62000,
    summary: 'Cerita dan pengetahuan tentang tradisi kuliner di Jawa Barat.',
    colorValue: 0xff8a536c,
  ),
];

Book bookById(String id) => demoBooks.firstWhere((book) => book.id == id);
String rupiah(int value) =>
    'Rp ${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';

class BookCover extends StatelessWidget {
  const BookCover({super.key, required this.book});
  final Book book;
  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: .72,
    child: Container(
      decoration: BoxDecoration(
        color: book.color,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.menu_book_rounded, color: Colors.white, size: 22),
          const Spacer(),
          Text(
            book.title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            book.publisher,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 9),
          ),
          const SizedBox(height: 10),
          Container(
            height: 3,
            width: 42,
            decoration: BoxDecoration(
              color: Colors.white70,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    ),
  );
}
