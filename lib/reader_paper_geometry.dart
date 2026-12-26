import 'dart:typed_data';
import 'dart:ui';

class ReaderPaperMesh {
  ReaderPaperMesh({
    required this.outline,
    required this.positions,
    required this.uv,
    required this.indices,
    required this.normals,
  });

  final Path outline;
  final Float32List positions;
  final Float32List uv;
  final Uint16List indices;
  final Float32List normals;
}

class ReaderPaperGeometry {
  ReaderPaperGeometry({
    required this.size,
    required this.gap,
    required this.progress,
    double touchY = 0.5,
  }) : lift = 0.0,
       sheet = Path(),
       front = _emptyMesh(),
       back = _emptyMesh(),
       frontInk = _emptyMesh(),
       backInk = _emptyMesh();

  final Size size;
  final double gap;
  final double progress;
  final double lift;
  final Path sheet;
  final ReaderPaperMesh front;
  final ReaderPaperMesh back;
  final ReaderPaperMesh frontInk;
  final ReaderPaperMesh backInk;

  static ReaderPaperMesh _emptyMesh() => ReaderPaperMesh(
    outline: Path(),
    positions: Float32List(0),
    uv: Float32List(0),
    indices: Uint16List(0),
    normals: Float32List(0),
  );
}
