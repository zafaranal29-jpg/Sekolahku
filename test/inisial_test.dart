import 'package:flutter_test/flutter_test.dart';
import 'package:sekolahku/models/role.dart';

void main() {
  test('inisial melewati gelar sapaan', () {
    expect(inisialNama('Ibu Mega Ramadhani'), 'M');
    expect(inisialNama('Bapak Yusuf Wicaksono'), 'Y');
    expect(inisialNama('Hj. Siti Aminah'), 'S');
  });

  test('inisial normal dan data kosong', () {
    expect(inisialNama('Nadia Putri Ramadhani'), 'N');
    expect(inisialNama('  admin sekolah '), 'A');
    expect(inisialNama(''), '?');
    expect(inisialNama('   '), '?');
  });

  test('nama satu kata yang kebetulan seperti sapaan tetap utuh', () {
    expect(inisialNama('Ibu'), 'I');
  });
}
