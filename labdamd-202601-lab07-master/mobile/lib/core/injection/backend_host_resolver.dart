import 'package:flutter/foundation.dart';

/// Contrato para resolver o host/base URL do backend por ambiente/plataforma.
abstract class BackendHostResolver {
  String resolveBaseUrl();
}

/// Implementacao padrao:
/// - Android (emulador): usa 10.0.2.2 para acessar localhost da maquina host
/// - Demais plataformas: usa 127.0.0.1
class PlatformBackendHostResolver implements BackendHostResolver {
  const PlatformBackendHostResolver({this.port = 5000});

  final int port;

  @override
  String resolveBaseUrl() {
    final String host =
        (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
        ? '10.0.2.2'
        : '127.0.0.1';

    return 'http://$host:$port';
  }
}
