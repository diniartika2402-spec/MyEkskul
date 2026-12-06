
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class RiwayatPendaftaranPage extends StatefulWidget {
  final int userId;

  const RiwayatPendaftaranPage({
    super.key,
    required this.userId,
  });

  @override
  State<RiwayatPendaftaranPage> createState() =>
      _RiwayatPendaftaranPageState();
}

class _RiwayatPendaftaranPageState
    extends State<RiwayatPendaftaranPage> {
  static const Color teal = Color(0xFF0F766E);
  static const Color navy = Color(0xFF172C3F);
  static const Color background = Color(0xFFF4F7F7);

  static const String apiUrl =
      'http://10.0.2.2/myekskul_api/pendaftaran/siswa/riwayat.php';

  List<dynamic> riwayatList = [];

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    ambilRiwayat();
  }

  // MENGAMBIL RIWAYAT PENDAFTARAN

  Future<void> ambilRiwayat() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final response = await http
          .get(
            Uri.parse('$apiUrl?user_id=${widget.userId}'),
          )
          .timeout(const Duration(seconds: 15));

      final hasil = jsonDecode(response.body);

      if (response.statusCode != 200 ||
          hasil is! Map ||
          hasil['success'] != true ||
          hasil['data'] is! List) {
        throw Exception(
          hasil is Map
              ? hasil['message'] ??
                  'Gagal mengambil riwayat pendaftaran.'
              : 'Respons server tidak valid.',
        );
      }

      if (!mounted) return;

      setState(() {
        riwayatList = List<dynamic>.from(hasil['data']);
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      debugPrint('Gagal mengambil riwayat: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage =
            'Riwayat belum dapat dimuat. '
            'Periksa koneksi dan server.';
      });
    }
  }

  // FORMAT TANGGAL

  String formatTanggal(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return '-';
    }

    try {
      final tanggal = DateTime.parse(value.toString());

      const bulan = [
        'Januari',
        'Februari',
        'Maret',
        'April',
        'Mei',
        'Juni',
        'Juli',
        'Agustus',
        'September',
        'Oktober',
        'November',
        'Desember',
      ];

      return '${tanggal.day} '
          '${bulan[tanggal.month - 1]} '
          '${tanggal.year}';
    } catch (_) {
      return value.toString();
    }
  }

  // WARNA STATUS

  Color warnaStatus(String status) {
    switch (status.toLowerCase()) {
      case 'disetujui':
        return const Color(0xFF15803D);

      case 'ditolak':
        return const Color(0xFFDC2626);

      default:
        return const Color(0xFFD18A18);
    }
  }

  Color backgroundStatus(String status) {
    switch (status.toLowerCase()) {
      case 'disetujui':
        return const Color(0xFFDCFCE7);

      case 'ditolak':
        return const Color(0xFFFEE2E2);

      default:
        return const Color(0xFFFFF2D9);
    }
  }

  IconData iconStatus(String status) {
    switch (status.toLowerCase()) {
      case 'disetujui':
        return Icons.check_circle_rounded;

      case 'ditolak':
        return Icons.cancel_rounded;

      default:
        return Icons.hourglass_top_rounded;
    }
  }

  // PESAN STATUS

  String pesanStatus(String status) {
    switch (status.toLowerCase()) {
      case 'disetujui':
        return 'Pendaftaran ekstrakurikuler kamu telah disetujui.';

      case 'ditolak':
        return 'Pendaftaran ekstrakurikuler kamu ditolak.';

      default:
        return 'Pendaftaran sedang menunggu pemeriksaan admin.';
    }
  }

  // DETAIL RIWAYAT

  void tampilkanDetail(Map<String, dynamic> item) {
    final status = (item['status'] ?? 'menunggu').toString();
    final catatan = (item['catatan_admin'] ?? '').toString();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(25),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                const Text(
                  'Detail Pendaftaran',
                  style: TextStyle(
                    color: navy,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),

                const SizedBox(height: 20),

                Text(
                  (item['nama_ekskul'] ?? 'Ekstrakurikuler')
                      .toString(),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: navy,
                  ),
                ),

                const SizedBox(height: 14),

                _detailItem(
                  'Tanggal Pendaftaran',
                  formatTanggal(item['tanggal_daftar']),
                ),

                _detailItem(
                  'Status',
                  status.toUpperCase(),
                ),

                _detailItem(
                  'Alasan Pendaftaran',
                  (item['alasan'] ?? '-').toString(),
                ),

                if (catatan.trim().isNotEmpty) ...[
                  const SizedBox(height: 16),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF2D9),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: const Color(0xFFFFE2A8),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: Color(0xFFD18A18),
                              size: 18,
                            ),
                            SizedBox(width: 7),
                            Text(
                              'Catatan Admin',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF92400E),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          catatan,
                          style: const TextStyle(
                            color: Color(0xFF78350F),
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 45,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: teal,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              color: navy,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // BUILD HALAMAN

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: teal,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Riwayat Pendaftaran',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: isLoading
          ? _buildLoading()
          : errorMessage != null
              ? _buildError()
              : _buildContent(),
    );
  }

  // LOADING

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: teal),
          SizedBox(height: 14),
          Text(
            'Memuat riwayat pendaftaran...',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // CONTENT

  Widget _buildContent() {
    return RefreshIndicator(
      color: teal,
      onRefresh: ambilRiwayat,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _buildHeader(),

          const SizedBox(height: 22),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Riwayat Saya',
                  style: TextStyle(
                    color: navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDDF3EF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${riwayatList.length} pendaftaran',
                  style: const TextStyle(
                    color: teal,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          if (riwayatList.isEmpty)
            _buildEmpty()
          else
            ...riwayatList.map((rawItem) {
              if (rawItem is! Map) {
                return const SizedBox.shrink();
              }

              final item =
                  Map<String, dynamic>.from(rawItem);

              return _buildCard(item);
            }),

          const SizedBox(height: 15),

          const Center(
            child: Text(
              'MYEKSKUL • RIWAYAT PENDAFTARAN',
              style: TextStyle(
                color: Colors.black38,
                fontSize: 9,
                letterSpacing: 1,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // HEADER

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            navy,
            Color(0xFF214B55),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.history_rounded,
            color: Color(0xFF9FE0CE),
            size: 30,
          ),

          const SizedBox(height: 12),

          const Text(
            'Perjalanan Pendaftaranmu',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 7),

          Text(
            'Pantau seluruh riwayat pendaftaran '
            'ekstrakurikuler dan lihat hasil pemeriksaan admin.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // CARD RIWAYAT

  Widget _buildCard(Map<String, dynamic> item) {
    final nama = (item['nama_ekskul'] ?? 'Ekstrakurikuler')
        .toString();

    final status = (item['status'] ?? 'menunggu').toString();

    final tanggal = formatTanggal(item['tanggal_daftar']);

    final catatan = (item['catatan_admin'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE5ECEB),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          onTap: () => tampilkanDetail(item),
          borderRadius: BorderRadius.circular(17),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDDF3EF),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.groups_rounded,
                        color: teal,
                        size: 24,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            nama,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: navy,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            'Daftar: $tanggal',
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 5),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: backgroundStatus(status),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            iconStatus(status),
                            color: warnaStatus(status),
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              color: warnaStatus(status),
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F8F8),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    pesanStatus(status),
                    style: const TextStyle(
                      color: Color(0xFF52615F),
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ),

                if (status.toLowerCase() == 'ditolak' &&
                    catatan.trim().isNotEmpty) ...[
                  const SizedBox(height: 9),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFFD18A18),
                        size: 15,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Catatan admin: $catatan',
                          style: const TextStyle(
                            color: Color(0xFF92400E),
                            fontSize: 10,
                            height: 1.4,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 12),

                const Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'Lihat detail',
                      style: TextStyle(
                        color: teal,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 5),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: teal,
                      size: 15,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // DATA KOSONG

  Widget _buildEmpty() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 35,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.history_rounded,
            color: teal,
            size: 48,
          ),
          SizedBox(height: 13),
          Text(
            'Belum Ada Riwayat',
            style: TextStyle(
              color: navy,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Kamu belum memiliki riwayat pendaftaran '
            'ekstrakurikuler.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.black54,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ERROR

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: teal,
              size: 48,
            ),

            const SizedBox(height: 14),

            const Text(
              'Gagal Memuat Riwayat',
              style: TextStyle(
                color: navy,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              errorMessage ?? 'Terjadi kesalahan.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 12,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 18),

            ElevatedButton.icon(
              onPressed: ambilRiwayat,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: teal,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
