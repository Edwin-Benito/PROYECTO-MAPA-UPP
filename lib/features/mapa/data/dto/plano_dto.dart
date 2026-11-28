import 'package:potro_mapa/features/mapa/domain/entities/plano.dart';

/// Data Transfer Object: Plano.
class PlanoDTO {
  final String id;
  final String pisoId;
  final int version;
  final String url;
  final String formato;
  final DateTime? publicadoEn;

  const PlanoDTO({
    required this.id,
    required this.pisoId,
    required this.version,
    required this.url,
    required this.formato,
    this.publicadoEn,
  });

  factory PlanoDTO.fromJson(Map<String, dynamic> json) {
    return PlanoDTO(
      id: json['id'] as String,
      pisoId: json['piso_id'] as String,
      version: json['version'] as int,
      url: json['url'] as String,
      formato: json['formato'] as String,
      publicadoEn: json['publicado_en'] != null
          ? DateTime.tryParse(json['publicado_en'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'piso_id': pisoId,
      'version': version,
      'url': url,
      'formato': formato,
      'publicado_en': publicadoEn?.toIso8601String(),
    };
  }

  Plano toEntity() {
    return Plano(
      id: id,
      pisoId: pisoId,
      version: version,
      url: url,
      formato: formato,
      publicadoEn: publicadoEn,
    );
  }

  factory PlanoDTO.fromEntity(Plano plano) {
    return PlanoDTO(
      id: plano.id,
      pisoId: plano.pisoId,
      version: plano.version,
      url: plano.url,
      formato: plano.formato,
      publicadoEn: plano.publicadoEn,
    );
  }
}
