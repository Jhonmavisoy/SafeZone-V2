import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

class MapService extends ChangeNotifier {
  LatLng? _targetLocation;
  bool _shouldCenter = false;

  LatLng? get targetLocation => _targetLocation;
  bool get shouldCenter => _shouldCenter;

  void centerOn(double lat, double lng) {
    _targetLocation = LatLng(lat, lng);
    _shouldCenter = true;
    notifyListeners();
  }

  void consumeCenterRequest() {
    _shouldCenter = false;
    // No notificamos aquí para evitar bucles, el consumidor ya lo sabe
  }
}

final mapService = MapService();
