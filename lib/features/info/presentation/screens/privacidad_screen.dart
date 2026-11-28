import 'package:flutter/material.dart';

import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/core/widgets/tarjeta_info.dart';

/// Pantalla estática con la política de privacidad del Potro Mapa.
///
/// Describe el tratamiento de la información sin realizar consultas a red.
class PrivacidadScreen extends StatelessWidget {
  const PrivacidadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: moradoUpp,
        foregroundColor: fondo,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Política de privacidad',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: const [
          Text(
            'Potro Mapa es una aplicación académica de la Universidad '
            'Politécnica de Pachuca para consultar la ubicación y la '
            'información de los espacios del campus.',
            style: TextStyle(color: tinta, fontSize: 14, height: 1.45),
          ),
          SizedBox(height: 16),
          TarjetaInfo(
            titulo: 'Información que muestra la app',
            icono: Icons.dataset_outlined,
            child: Text(
              'El contenido del campus (edificios, niveles, espacios y puntos '
              'de perímetro) proviene de los datos del KML institucional y se '
              'consulta desde Supabase. Esta información es de carácter '
              'descriptivo y puede incluir nombres de ocupantes publicados en el catálogo.',
              style: TextStyle(color: gris, fontSize: 13, height: 1.45),
            ),
          ),
          SizedBox(height: 12),
          TarjetaInfo(
            titulo: 'Datos personales',
            icono: Icons.person_off_outlined,
            child: Text(
              'La aplicación no solicita cuentas, no recopila datos personales '
              'ni comparte información con fines publicitarios. No se guardan '
              'credenciales ni datos sensibles en el dispositivo.',
              style: TextStyle(color: gris, fontSize: 13, height: 1.45),
            ),
          ),
          SizedBox(height: 12),
          TarjetaInfo(
            titulo: 'Ubicación del dispositivo',
            icono: Icons.my_location,
            child: Text(
              'Potro Mapa solicita una posición puntual cuando pulsas Mi ubicación. '
              'La usa en pantalla o para elegir un origen y no guarda un historial.',
              style: TextStyle(color: gris, fontSize: 13, height: 1.45),
            ),
          ),
          SizedBox(height: 12),
          TarjetaInfo(
            titulo: 'Servicios de terceros',
            icono: Icons.cloud_outlined,
            child: Text(
              'La app utiliza servicios de mapas (Mapbox) para '
              'mostrar el plano del campus y Supabase para almacenar y '
              'consultar el catálogo de espacios. Dichos servicios pueden '
              'registrar datos técnicos de conexión conforme a sus propias '
              'políticas.',
              style: TextStyle(color: gris, fontSize: 13, height: 1.45),
            ),
          ),
          SizedBox(height: 12),
          TarjetaInfo(
            titulo: 'Contacto',
            icono: Icons.mail_outline,
            child: Text(
              'Para dudas sobre esta política o sobre la información del campus, '
              'acude a los canales oficiales de la Universidad Politécnica de '
              'Pachuca.',
              style: TextStyle(color: gris, fontSize: 13, height: 1.45),
            ),
          ),
          SizedBox(height: 24),
          Text(
            'Última actualización: versión 1.0.0',
            textAlign: TextAlign.center,
            style: TextStyle(color: gris, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}
