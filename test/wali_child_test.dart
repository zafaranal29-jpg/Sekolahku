import 'package:flutter_test/flutter_test.dart';

import 'package:sekolahku/models/academic.dart';
import 'package:sekolahku/models/session.dart';

/// Regresi bug "wali punya 3 anak, tapi layar Akademik bilang belum tertaut":
/// anak aktif harus dipancarkan lewat notifier supaya layar lain ikut berubah.
void main() {
  test('setActiveChild memancarkan perubahan ke notifier', () {
    final seen = <ActiveChild>[];
    void listener() => seen.add(Session.child.value);
    Session.child.addListener(listener);

    Session.setActiveChild(
        nis: '2526047', name: 'Mutiara Anindita', kelas: 'XIIC');

    expect(Session.activeChildNis, '2526047');
    expect(Session.activeChildKelas, 'XIIC');
    expect(seen, isNotEmpty);
    expect(seen.last.nis, '2526047');
    expect(seen.last.isNotEmpty, isTrue);

    Session.clear();
    expect(Session.child.value.isEmpty, isTrue);
    expect(Session.activeChildNis, isNull);

    Session.child.removeListener(listener);
  });

  test('ParentLink membaca id dokumen gabungan <nis>__<uid>', () {
    final l = ParentLink.fromDoc('2526047__abc123', {
      'studentId': '2526047',
      'studentName': 'Mutiara Anindita',
      'kelas': 'XIIC',
      'parentUid': 'abc123',
      'status': 'Disetujui',
    });
    expect(l.docId, '2526047__abc123');
    expect(l.nis, '2526047');
    expect(l.approved, isTrue);
  });

  test('ParentLink tetap kompatibel dengan dokumen lama (id = NIS)', () {
    final l = ParentLink.fromDoc('2526047', {
      'studentName': 'Mutiara Anindita',
      'kelas': 'XIIC',
      'parentUid': 'abc123',
      'status': 'Menunggu',
    });
    expect(l.docId, '2526047');
    expect(l.nis, '2526047');
    expect(l.approved, isFalse);
  });
}
