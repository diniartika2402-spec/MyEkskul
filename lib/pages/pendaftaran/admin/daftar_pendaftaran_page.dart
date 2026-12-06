
import 'package:flutter/material.dart';

class DaftarPendaftaranPage extends StatelessWidget {
  const DaftarPendaftaranPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Pendaftaran'),
        backgroundColor: const Color(0xFF0F766E),
        foregroundColor: Colors.white,
      ),
      body: const Center(
        child: Text('Halaman Daftar Pendaftaran Admin'),
      ),
    );
  }
}
