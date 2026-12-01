import 'package:flutter/material.dart';

import 'package:sekolahku/core/theme.dart';
import 'package:sekolahku/models/session.dart';
import 'package:sekolahku/widgets/widgets.dart';
import 'package:sekolahku/views/layanan/aspirasi_screen.dart';
import 'package:sekolahku/views/layanan/lost_found_screen.dart';
import 'package:sekolahku/views/layanan/pengaduan_screen.dart';

/// Pusat layanan sekolah: pengaduan fasilitas, aspirasi anonim, dan
/// lost & found. Mengikuti kartu hero navy pada desain "Layanan Siswa".
class LayananScreen extends StatelessWidget {
  final bool asTab;
  const LayananScreen({super.key, this.asTab = true});

  @override
  Widget build(BuildContext c) => AppPage.named(
        'Layanan',
        back: !asTab,
        children: [
          GCard(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.support_agent_rounded,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('Bantuan sekolah',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700)),
                ),
              ]),
              const SizedBox(height: 12),
              const Text('Ada yang bisa kami bantu hari ini?',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      height: 1.35,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text('Respon cepat 1×24 jam pada hari sekolah.',
                  style: TextStyle(color: Colors.white70, fontSize: 11.5)),
            ]),
          ),
          const H('Pilih layanan'),
          actionCard(
            emoji: '🛠️',
            title: 'Pengaduan fasilitas',
            sub: 'Laporkan AC, proyektor, kursi, atau ruang kelas yang bermasalah.',
            bg: kBlueBg,
            onTap: () => go(c, const PengaduanScreen()),
          ),
          actionCard(
            emoji: '💬',
            title: 'Aspirasi',
            sub: 'Sampaikan usulan — bisa dikirim anonim ke wali kelas.',
            bg: kGreenBg,
            onTap: () => go(c, const AspirasiScreen()),
          ),
          actionCard(
            emoji: '🎒',
            title: 'Lost & found',
            sub: 'Barang hilang atau ditemukan di lingkungan sekolah.',
            bg: kYellowBg,
            onTap: () => go(c, const LostFoundScreen()),
          ),
          if (Session.isSiswa || Session.isWali) ...[
            const SizedBox(height: 6),
            Card2(
              color: kLavenderBg,
              child: Row(children: [
                const Icon(Icons.schedule_rounded, size: 16, color: kMuted),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Laporan yang sudah dikirim bisa dipantau dari menu masing-masing layanan.',
                    style: TextStyle(color: kMuted, fontSize: 11, height: 1.45),
                  ),
                ),
              ]),
            ),
          ],
        ],
      );
}