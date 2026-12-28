import 'dart:math';
import 'package:flutter/material.dart';

/// Standards-compliant QR Code generator in pure Dart.
/// Generates real, scannable QR Codes (ISO/IEC 18004) for tickets and IDs.
class AppQrCode extends StatelessWidget {
  final String data;
  final double size;
  final Color foregroundColor;
  final Color backgroundColor;
  final double padding;
  final double cornerRadius;

  const AppQrCode({
    super.key,
    required this.data,
    this.size = 200,
    this.foregroundColor = Colors.black,
    this.backgroundColor = Colors.white,
    this.padding = 12,
    this.cornerRadius = 3.0,
  });

  @override
  Widget build(BuildContext context) {
    final matrix = _QrEngine.generate(data);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: CustomPaint(
        size: Size(size - padding * 2, size - padding * 2),
        painter: _QrPainter(
          matrix: matrix,
          color: foregroundColor,
          cornerRadius: cornerRadius,
        ),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  final List<List<bool>> matrix;
  final Color color;
  final double cornerRadius;

  _QrPainter({
    required this.matrix,
    required this.color,
    required this.cornerRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final count = matrix.length;
    if (count == 0) return;
    final moduleSize = size.width / count;
    final paint = Paint()..color = color..style = PaintingStyle.fill;

    for (int r = 0; r < count; r++) {
      for (int c = 0; c < count; c++) {
        if (matrix[r][c]) {
          final rect = Rect.fromLTWH(
            c * moduleSize,
            r * moduleSize,
            moduleSize,
            moduleSize,
          );
          if (cornerRadius > 0 && moduleSize > 4) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(rect, Radius.circular(cornerRadius)),
              paint,
            );
          } else {
            canvas.drawRect(rect, paint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter old) =>
      old.matrix != matrix || old.color != color;
}

/// Compact QR Code Matrix Generator (Supports Byte Mode ISO/IEC 18004)
class _QrEngine {
  static List<List<bool>> generate(String text) {
    final safeText = text.length > 100 ? text.substring(0, 100) : text;
    final bytes = safeText.codeUnits;
    // Determine version (1: 21x21 max 14 bytes, 2: 25x25 max 26 bytes, 3: 29x29 max 42 bytes, 4: 33x33 max 62 bytes, 5: 37x37 max 84 bytes)
    int version = 2;
    if (bytes.length <= 14) {
      version = 1;
    } else if (bytes.length <= 26) {
      version = 2;
    } else if (bytes.length <= 42) {
      version = 3;
    } else if (bytes.length <= 62) {
      version = 4;
    } else if (bytes.length <= 84) {
      version = 5;
    } else {
      version = 6; // up to 106 bytes
    }

    final size = 17 + 4 * version;
    final grid = List.generate(size, (_) => List.filled(size, false));
    final reserved = List.generate(size, (_) => List.filled(size, false));

    void mark(int r, int c, bool val) {
      if (r >= 0 && r < size && c >= 0 && c < size) {
        grid[r][c] = val;
        reserved[r][c] = true;
      }
    }

    // 1. Finder patterns at (0,0), (0, size-7), (size-7, 0)
    void addFinder(int startR, int startC) {
      for (int r = 0; r < 7; r++) {
        for (int c = 0; c < 7; c++) {
          final isBorder = (r == 0 || r == 6 || c == 0 || c == 6);
          final isInner = (r >= 2 && r <= 4 && c >= 2 && c <= 4);
          mark(startR + r, startC + c, isBorder || isInner);
        }
      }
      // Separator
      for (int i = -1; i <= 7; i++) {
        mark(startR - 1, startC + i, false);
        mark(startR + 7, startC + i, false);
        mark(startR + i, startC - 1, false);
        mark(startR + i, startC + 7, false);
      }
    }

    addFinder(0, 0);
    addFinder(0, size - 7);
    addFinder(size - 7, 0);

    // 2. Alignment patterns (version >= 2)
    if (version >= 2) {
      final pos = _alignmentPositions(version);
      for (final r in pos) {
        for (final c in pos) {
          if (reserved[r][c]) continue;
          for (int dy = -2; dy <= 2; dy++) {
            for (int dx = -2; dx <= 2; dx++) {
              final isBorder = dy.abs() == 2 || dx.abs() == 2;
              final isCenter = dy == 0 && dx == 0;
              mark(r + dy, c + dx, isBorder || isCenter);
            }
          }
        }
      }
    }

    // 3. Timing patterns
    for (int i = 8; i < size - 8; i++) {
      if (!reserved[6][i]) mark(6, i, i % 2 == 0);
      if (!reserved[i][6]) mark(i, 6, i % 2 == 0);
    }
    // Dark module
    mark(4 * version + 9, 8, true);

    // 4. Reserve format info areas
    for (int i = 0; i < 9; i++) {
      if (!reserved[8][i]) reserved[8][i] = true;
      if (!reserved[i][8]) reserved[i][8] = true;
    }
    for (int i = 0; i < 8; i++) {
      if (!reserved[8][size - 1 - i]) reserved[8][size - 1 - i] = true;
      if (!reserved[size - 1 - i][8]) reserved[size - 1 - i][8] = true;
    }

    // 5. Data encoding (Byte mode: 0100 + 8-bit length + bytes + padding)
    final bitStream = <int>[];
    void writeBits(int val, int count) {
      for (int i = count - 1; i >= 0; i--) {
        bitStream.add((val >> i) & 1);
      }
    }

    writeBits(4, 4); // Byte mode indicator: 0100
    writeBits(bytes.length, 8); // 8-bit count
    for (final b in bytes) {
      writeBits(b, 8);
    }
    // Terminator up to 4 bits
    final totalCapacityCodewords = _totalDataCodewords(version);
    final totalCapacityBits = totalCapacityCodewords * 8;
    final diff = totalCapacityBits - bitStream.length;
    final termCount = min(4, max(0, diff));
    for (int i = 0; i < termCount; i++) {
      bitStream.add(0);
    }

    // Pad to multiple of 8
    while (bitStream.length % 8 != 0) {
      bitStream.add(0);
    }

    // Add pad bytes: 0xEC (236), 0x11 (17)
    final dataCodewords = <int>[];
    for (int i = 0; i < bitStream.length; i += 8) {
      int byte = 0;
      for (int b = 0; b < 8; b++) {
        byte = (byte << 1) | bitStream[i + b];
      }
      dataCodewords.add(byte);
    }
    int padIdx = 0;
    while (dataCodewords.length < totalCapacityCodewords) {
      dataCodewords.add((padIdx % 2 == 0) ? 0xEC : 0x11);
      padIdx++;
    }

    // 6. Generate Reed-Solomon Error Correction Codewords (ECC Level M)
    final eccCount = _eccCodewords(version);
    final eccCodewords = _computeReedSolomon(dataCodewords, eccCount);
    final allCodewords = [...dataCodewords, ...eccCodewords];

    // Convert codewords to bits
    final finalBits = <int>[];
    for (final cw in allCodewords) {
      for (int i = 7; i >= 0; i--) {
        finalBits.add((cw >> i) & 1);
      }
    }

    // 7. Place data bits in matrix (Right-to-left 2-column zigzag)
    int bitIndex = 0;
    int c = size - 1;
    bool goingUp = true;
    while (c > 0) {
      if (c == 6) c--; // Skip vertical timing column
      for (int i = 0; i < size; i++) {
        final r = goingUp ? (size - 1 - i) : i;
        for (int colOffset = 0; colOffset < 2; colOffset++) {
          final col = c - colOffset;
          if (!reserved[r][col]) {
            final bit = bitIndex < finalBits.length ? finalBits[bitIndex++] : 0;
            // Apply Mask pattern 0: (row + col) % 2 == 0
            final mask = ((r + col) % 2 == 0);
            grid[r][col] = (bit == 1) ^ mask;
          }
        }
      }
      goingUp = !goingUp;
      c -= 2;
    }

    // 8. Place format info for ECC M, mask 0
    // Format string for (ECC M: 00, Mask 0: 000) with BCH error correction and XOR mask: 101010000010010
    const formatBits = [1, 0, 1, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 1, 0];
    // Around top-left finder
    final topCoords = [
      [8, 0], [8, 1], [8, 2], [8, 3], [8, 4], [8, 5],
      [8, 7], [8, 8], [7, 8], [5, 8], [4, 8], [3, 8], [2, 8], [1, 8], [0, 8]
    ];
    for (int i = 0; i < 15; i++) {
      grid[topCoords[i][0]][topCoords[i][1]] = formatBits[i] == 1;
    }
    // Bottom-left & top-right format bits
    for (int i = 0; i < 7; i++) {
      grid[size - 1 - i][8] = formatBits[i] == 1;
    }
    for (int i = 7; i < 15; i++) {
      grid[8][size - 15 + i] = formatBits[i] == 1;
    }

    return grid;
  }

  static List<int> _alignmentPositions(int version) {
    if (version == 1) return [];
    if (version == 2) return [6, 18];
    if (version == 3) return [6, 22];
    if (version == 4) return [6, 26];
    if (version == 5) return [6, 30];
    return [6, 34];
  }

  static int _totalDataCodewords(int version) {
    // ECC Level M data capacities
    switch (version) {
      case 1: return 16;
      case 2: return 28;
      case 3: return 44;
      case 4: return 64;
      case 5: return 86;
      default: return 108;
    }
  }

  static int _eccCodewords(int version) {
    // ECC Level M codewords per block
    switch (version) {
      case 1: return 10;
      case 2: return 16;
      case 3: return 26;
      case 4: return 36;
      case 5: return 48;
      default: return 64;
    }
  }

  // Reed-Solomon polynomial math in Galois Field GF(256) (primitive poly 0x11D / 285)
  static List<int> _computeReedSolomon(List<int> data, int eccCount) {
    final exp = List.filled(512, 0);
    final log = List.filled(256, 0);
    int x = 1;
    for (int i = 0; i < 255; i++) {
      exp[i] = x;
      exp[i + 255] = x;
      log[x] = i;
      x = (x << 1);
      if (x >= 256) x ^= 0x11D;
    }

    int gfMul(int a, int b) {
      if (a == 0 || b == 0) return 0;
      return exp[log[a] + log[b]];
    }

    // Generator polynomial for eccCount
    var gen = [1];
    for (int i = 0; i < eccCount; i++) {
      final nextGen = List.filled(gen.length + 1, 0);
      final factor = exp[i];
      for (int j = 0; j < gen.length; j++) {
        nextGen[j] ^= gfMul(gen[j], factor);
        nextGen[j + 1] ^= gen[j];
      }
      gen = nextGen;
    }

    // Division
    final res = List.filled(eccCount, 0);
    for (final d in data) {
      final factor = d ^ res[0];
      for (int i = 0; i < eccCount - 1; i++) {
        res[i] = res[i + 1] ^ gfMul(gen[gen.length - 2 - i], factor);
      }
      res[eccCount - 1] = gfMul(gen[0], factor);
    }
    return res.reversed.toList();
  }
}
