import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/marcador_gps.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el círculo conserva el radio geográfico comunicado por GPS', () {
    const centro = LatLng(19.98, -98.68);
    const distance = DistanceHaversine();
    final anillo = anilloPrecision(centro, 37);
    expect(anillo.first, anillo.last);
    expect(anillo, hasLength(49));
    for (final punto in anillo) {
      expect(distance(centro, punto), closeTo(37, .5));
    }
  });

  test('origen y llegada tienen símbolos propios de igual tamaño', () async {
    final origen =
        await crearImagenExtremoRuta(destino: false) as StyleImageRgba;
    final llegada =
        await crearImagenExtremoRuta(destino: true) as StyleImageRgba;
    expect((origen.width, origen.height), (96, 96));
    expect((llegada.width, llegada.height), (96, 96));
    expect(origen.pixels, isNot(orderedEquals(llegada.pixels)));
  });

  test(
    'el recurso vectorial se rasteriza localmente con tres escalas por punto',
    () async {
      final imagen = await crearImagenGps() as StyleImageRgba;
      expect(imagen.width, 120);
      expect(imagen.height, 120);
      expect(imagen.pixels, hasLength(120 * 120 * 4));
    },
  );
}
