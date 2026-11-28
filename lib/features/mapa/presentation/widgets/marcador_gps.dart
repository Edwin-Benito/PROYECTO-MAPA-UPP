import 'dart:ui' as ui;

import 'package:latlong2/latlong.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../../../core/tema/tema.dart';
import '../../../../core/tema/tema_mapa.dart';

/// Dibujo original del perfil de un caballo, en un lienzo de 40 puntos.
Future<StyleImage> crearImagenGps() async {
  const escala = 3;
  const lado = 40 * escala;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)..scale(escala.toDouble());
  final pincel = ui.Paint()..color = const ui.Color(0xFFFFFFFF);
  canvas.drawCircle(const ui.Offset(20, 20), 19, pincel);
  pincel.color = moradoUpp;
  canvas.drawCircle(const ui.Offset(20, 20), 16.8, pincel);
  pincel.color = const ui.Color(0xFFFFFFFF);
  final silueta = ui.Path()
    ..moveTo(11, 30)
    ..cubicTo(12, 25, 11, 19, 15, 15)
    ..lineTo(15, 9)
    ..quadraticBezierTo(18, 9, 20, 13)
    ..lineTo(23, 9)
    ..lineTo(24, 15)
    ..quadraticBezierTo(25, 16, 27, 19)
    ..lineTo(31, 23)
    ..quadraticBezierTo(31, 25, 28, 27)
    ..quadraticBezierTo(25, 27, 22, 24)
    ..quadraticBezierTo(19, 26, 21, 30)
    ..close();
  canvas.drawPath(silueta, pincel);
  pincel.color = moradoUpp;
  canvas.drawCircle(const ui.Offset(23.7, 18.2), 1, pincel);
  return _imagen(recorder, lado);
}

/// Origen y llegada se distinguen por el símbolo, el contorno y el color.
Future<StyleImage> crearImagenExtremoRuta({required bool destino}) {
  const escala = 3;
  const lado = 32 * escala;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)..scale(escala.toDouble());
  final pincel = ui.Paint()..color = const ui.Color(0xFFFFFFFF);
  const centro = ui.Offset(16, 16);
  canvas.drawCircle(centro, 15, pincel);
  pincel.color = destino ? doradoUpp : TemaMapa.origenRuta;
  canvas.drawCircle(centro, 13, pincel);
  if (destino) {
    pincel.color = tinta;
    final bandera = ui.Path()
      ..moveTo(11, 8)
      ..lineTo(22, 9.5)
      ..lineTo(19, 13)
      ..lineTo(22, 16)
      ..lineTo(13, 15)
      ..lineTo(13, 24)
      ..lineTo(11, 24)
      ..close();
    canvas.drawPath(bandera, pincel);
  } else {
    pincel.color = const ui.Color(0xFFFFFFFF);
    canvas.drawCircle(
      centro,
      6,
      pincel
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(centro, 2, pincel..style = ui.PaintingStyle.fill);
  }
  return _imagen(recorder, lado);
}

Future<StyleImage> _imagen(ui.PictureRecorder recorder, int lado) async {
  final dibujo = recorder.endRecording();
  try {
    final imagen = await dibujo.toImage(lado, lado);
    try {
      final bytes = await imagen.toByteData(format: ui.ImageByteFormat.rawRgba);
      return StyleImage.rgba(
        width: lado,
        height: lado,
        pixels: bytes!.buffer.asUint8List(),
      );
    } finally {
      imagen.dispose();
    }
  } finally {
    dibujo.dispose();
  }
}

/// Anillo geodésico cerrado, independiente del nivel de zoom.
List<LatLng> anilloPrecision(LatLng centro, double metros) {
  const distance = DistanceHaversine();
  final anillo = [
    for (var i = 0; i < 48; i++) distance.offset(centro, metros, 180 - i * 7.5),
  ];
  return [...anillo, anillo.first];
}
