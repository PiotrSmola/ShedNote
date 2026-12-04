// Test helper that writes ZIP archives byte by byte, so tests can build archives a normal encoder refuses to
// produce, such as an entry whose zip64 size field says -1.

import 'dart:io';
import 'dart:typed_data';

class RawZipEntry {
  RawZipEntry(this.name, this.data, {this.zip64Size});

  final String name;
  final List<int> data;
  final int? zip64Size;
}

Uint8List rawZip(List<RawZipEntry> entries) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  void u16(BytesBuilder b, int v) => b.add([v & 0xff, (v >> 8) & 0xff]);
  void u32(BytesBuilder b, int v) => b.add([for (var i = 0; i < 4; i++) (v >> (8 * i)) & 0xff]);
  void u64(BytesBuilder b, int v) => b.add([for (var i = 0; i < 8; i++) (v >> (8 * i)) & 0xff]);
  for (final entry in entries) {
    final offset = out.length;
    final payload = ZLibCodec(raw: true).encode(entry.data);
    final name = entry.name.codeUnits;
    final declared = entry.zip64Size != null ? 0xffffffff : entry.data.length;
    u32(out, 0x04034b50);
    u16(out, 45);
    u16(out, 0);
    u16(out, 8);
    u16(out, 0);
    u16(out, 0x21);
    u32(out, 0);
    u32(out, payload.length);
    u32(out, entry.zip64Size != null ? 0 : declared);
    u16(out, name.length);
    u16(out, 0);
    out
      ..add(name)
      ..add(payload);
    final extra = BytesBuilder();
    if (entry.zip64Size != null) {
      u16(extra, 1);
      u16(extra, 8);
      u64(extra, entry.zip64Size!);
    }
    final extraBytes = extra.toBytes();
    u32(central, 0x02014b50);
    u16(central, 20);
    u16(central, 45);
    u16(central, 0);
    u16(central, 8);
    u16(central, 0);
    u16(central, 0x21);
    u32(central, 0);
    u32(central, payload.length);
    u32(central, declared);
    u16(central, name.length);
    u16(central, extraBytes.length);
    u16(central, 0);
    u16(central, 0);
    u16(central, 0);
    u32(central, 0);
    u32(central, offset);
    central
      ..add(name)
      ..add(extraBytes);
  }
  final directoryOffset = out.length;
  final directory = central.toBytes();
  out.add(directory);
  u32(out, 0x06054b50);
  u16(out, 0);
  u16(out, 0);
  u16(out, entries.length);
  u16(out, entries.length);
  u32(out, directory.length);
  u32(out, directoryOffset);
  u16(out, 0);
  return out.toBytes();
}
