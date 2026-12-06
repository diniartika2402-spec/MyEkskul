
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class NotifikasiPage extends StatefulWidget {
  final int userId;

  const NotifikasiPage({
    super.key,
    required this.userId,
  });

  @override
  State<NotifikasiPage> createState() =>
      _NotifikasiPageState();
}

class _NotifikasiPageState extends State<NotifikasiPage> {
  static const Color teal = Color(0xFF0F766E);
  static const Color background = Color(0xFFF4F7F7);

  static const String baseUrl =
      'http://10.0.2.2/myekskul_api';

  List<dynamic> daftarNotifikasi = [];

  int jumlahBelumDibaca = 0;

  bool isLoading = true;
  String? errorMessage;

  // Mencegah notifikasi yang sama diproses berkali-kali.
  final Set<int> sedangDiproses = {};

  @override
  void initState() {
    super.initState();
    _ambilNotifikasi();
  }

  // =====================================
  // AMBIL NOTIFIKASI
  // =====================================

  Future<void> _ambilNotifikasi() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final response = await http.get(
        Uri.parse(
          '$baseUrl/notifikasi/siswa/get.php'
          '?user_id=${widget.userId}',
        ),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (data is! Map ||
          response.statusCode != 200 ||
          data['success'] != true) {
        throw Exception(
          data is Map
              ? data['message'] ?? 'Gagal mengambil notifikasi'
              : 'Respons server tidak valid',
        );
      }

      if (!mounted) return;

      setState(() {
        daftarNotifikasi = data['data'] ?? [];

        jumlahBelumDibaca =
            int.tryParse(
              data['jumlah_belum_dibaca'].toString(),
            ) ?? 0;

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  // =====================================
  // CEK STATUS DIBACA
  // =====================================

  bool _sudahDibaca(dynamic value) {
    return value.toString() == '1';
  }

  // =====================================
  // TANDAI NOTIFIKASI SUDAH DIBACA
  // =====================================

  Future<void> _tandaiSudahDibaca(
    Map<String, dynamic> item,
  ) async {
    final int id =
        int.tryParse(item['id'].toString()) ?? 0;

    if (id <= 0) return;

    // Jika sudah dibaca, tidak perlu mengirim request lagi.
    if (_sudahDibaca(item['dibaca'])) return;

    // Hindari request ganda.
    if (sedangDiproses.contains(id)) return;

    setState(() {
      sedangDiproses.add(id);
    });

    try {
      final response = await http.post(
        Uri.parse(
          '$baseUrl/notifikasi/siswa/read.php',
        ),
        body: {
          'id': id.toString(),
          'user_id': widget.userId.toString(),
        },
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (data is! Map ||
          response.statusCode != 200 ||
          data['success'] != true) {
        throw Exception(
          data is Map
              ? data['message'] ?? 'Gagal memperbarui notifikasi'
              : 'Respons server tidak valid',
        );
      }

      if (!mounted) return;

      // Perbarui tampilan tanpa memuat ulang seluruh halaman.
      setState(() {
        final index = daftarNotifikasi.indexWhere(
          (element) =>
              element['id'].toString() == id.toString(),
        );

        if (index != -1) {
          daftarNotifikasi[index]['dibaca'] = 1;
        }

        jumlahBelumDibaca =
            int.tryParse(
              data['jumlah_belum_dibaca'].toString(),
            ) ?? 0;

        sedangDiproses.remove(id);
      });

    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangDiproses.remove(id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menandai notifikasi: $e',
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // =====================================
  // WARNA BERDASARKAN TIPE
  // =====================================

  Color _warnaTipe(String tipe) {
    if (tipe == 'disetujui') {
      return Colors.green;
    }

    if (tipe == 'ditolak') {
      return Colors.red;
    }

    return Colors.orange;
  }

  IconData _ikonTipe(String tipe) {
    if (tipe == 'disetujui') {
      return Icons.check_circle_rounded;
    }

    if (tipe == 'ditolak') {
      return Icons.cancel_rounded;
    }

    return Icons.notifications_rounded;
  }

  // =====================================
  // FORMAT TANGGAL
  // =====================================

  String _formatTanggal(dynamic tanggal) {
    if (tanggal == null) return '-';

    try {
      final date = DateTime.parse(
        tanggal.toString().replaceFirst(' ', 'T'),
      );

      final tanggalFormat =
          '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';

      final jamFormat =
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';

      return '$tanggalFormat • $jamFormat';
    } catch (_) {
      return tanggal.toString();
    }
  }

  // =====================================
  // KARTU NOTIFIKASI
  // =====================================

  Widget _buildCard(Map<String, dynamic> item) {
    final tipe = item['tipe']?.toString() ?? '';

    final dibaca = _sudahDibaca(item['dibaca']);

    final warna = _warnaTipe(tipe);

    final id = int.tryParse(item['id'].toString()) ?? 0;

    final sedangMemproses =
        sedangDiproses.contains(id);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _tandaiSudahDibaca(item),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: dibaca
                ? Colors.white
                : const Color(0xFFE6F4F1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: dibaca
                  ? const Color(0xFFE5ECEA)
                  : teal.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  _ikonTipe(tipe),
                  color: warna,
                  size: 25,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item['judul']?.toString()
                                ?? 'Notifikasi',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF203331),
                            ),
                          ),
                        ),

                        if (!dibaca)
                          Container(
                            width: 9,
                            height: 9,
                            decoration: const BoxDecoration(
                              color: teal,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 7),

                    Text(
                      item['pesan']?.toString() ?? '-',
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 13,
                          color: Colors.grey.shade600,
                        ),

                        const SizedBox(width: 5),

                        Text(
                          _formatTanggal(
                            item['tanggal_dibuat'],
                          ),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),

                    if (!dibaca) ...[
                      const SizedBox(height: 8),

                      Text(
                        sedangMemproses
                            ? 'Memperbarui...'
                            : 'Belum dibaca',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: teal,
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 8),

                      const Text(
                        'Sudah dibaca',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================
  // BUILD
  // =====================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        title: const Text(
          'Notifikasi',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: teal,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _ambilNotifikasi,
            icon: const Icon(
              Icons.refresh_rounded,
            ),
            tooltip: 'Muat ulang',
          ),
        ],
      ),

      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pemberitahuan Kamu',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF203331),
                      ),
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCCFBF1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$jumlahBelumDibaca belum dibaca',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: teal,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: teal,
                      ),
                    )
                  : errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: Colors.red,
                                  size: 45,
                                ),

                                const SizedBox(height: 12),

                                Text(
                                  errorMessage!,
                                  textAlign: TextAlign.center,
                                ),

                                const SizedBox(height: 12),

                                ElevatedButton(
                                  onPressed: _ambilNotifikasi,
                                  child: const Text('Coba Lagi'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : daftarNotifikasi.isEmpty
                          ? const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.notifications_none_rounded,
                                    size: 65,
                                    color: Colors.grey,
                                  ),

                                  SizedBox(height: 12),

                                  Text(
                                    'Belum ada notifikasi',
                                    style: TextStyle(
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _ambilNotifikasi,
                              color: teal,
                              child: ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  16, 0, 16, 25,
                                ),
                                itemCount: daftarNotifikasi.length,
                                itemBuilder: (context, index) {
                                  final item =
                                      Map<String, dynamic>.from(
                                    daftarNotifikasi[index],
                                  );

                                  return _buildCard(item);
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
