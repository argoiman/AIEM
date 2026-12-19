import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Pose maskot Bintang. Setiap pose punya gambar WebP 1x/2.0x/3.0x di
/// `assets/mascot/` (kanvas sama, jadi ukuran karakter konsisten antar pose).
enum MascotPose {
  menyapa('menyapa', 'Bintang melambaikan tangan'),
  megafon('megafon', 'Bintang memegang megafon'),
  bingung('bingung', 'Bintang mencari dengan kaca pembesar'),
  merayakan('merayakan', 'Bintang merayakan'),
  sedih('sedih', 'Bintang terlihat sedih'),
  berpikir('berpikir', 'Bintang sedang berpikir'),
  membawaJam('membawa_jam', 'Bintang membawa stopwatch'),
  membawaKalkulator('membawa_kalkulator', 'Bintang membawa kalkulator'),
  membawaMap('membawa_map', 'Bintang membawa map dokumen'),
  membawaKamera('membawa_kamera', 'Bintang membawa kamera'),
  membawaPenggaris('membawa_penggaris', 'Bintang membawa penggaris dan denah');

  final String file;
  final String description;

  const MascotPose(this.file, this.description);

  String get asset => 'assets/mascot/$file.webp';
}

/// Rasio lebar : tinggi kanvas gambar maskot.
const double kMascotAspectRatio = 217 / 180;

/// Gambar maskot statis. Bersifat dekoratif secara default (tidak dibacakan
/// pembaca layar) karena teks di sekitarnya sudah menjelaskan konteksnya.
class AiemMascot extends StatelessWidget {
  final MascotPose pose;
  final double height;
  final bool decorative;

  const AiemMascot({
    super.key,
    required this.pose,
    this.height = 120,
    this.decorative = true,
  });

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      pose.asset,
      height: height,
      width: height * kMascotAspectRatio,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: decorative,
      semanticLabel: decorative ? null : pose.description,
      errorBuilder: (_, _, _) =>
          SizedBox(height: height, width: height * kMascotAspectRatio),
    );
    return image;
  }
}

/// Animasi maskot melompat (Lottie) untuk status memuat.
/// Jika pengguna mematikan animasi di sistem, animasi berhenti di frame awal.
class AiemMascotLoading extends StatelessWidget {
  final double size;
  final String semanticLabel;

  const AiemMascotLoading({
    super.key,
    this.size = 140,
    this.semanticLabel = 'Memuat',
  });

  static const String asset = 'assets/mascot/loading.json';

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      label: semanticLabel,
      liveRegion: true,
      child: ExcludeSemantics(
        child: Lottie.asset(
          asset,
          width: size,
          height: size,
          fit: BoxFit.contain,
          repeat: !reduceMotion,
          animate: !reduceMotion,
          errorBuilder: (_, _, _) => SizedBox(
            width: size,
            height: size,
            child: const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
