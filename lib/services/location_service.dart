import 'package:location/location.dart';

class LocationService {
  static final Location _location = Location();

  static Future<bool> checkAndRequestPermission() async {
    bool serviceEnabled = await _location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await _location.requestService();
      if (!serviceEnabled) {
        return false;
      }
    }

    PermissionStatus permissionGranted = await _location.hasPermission();
    if (permissionGranted == PermissionStatus.denied) {
      permissionGranted = await _location.requestPermission();
      if (permissionGranted != PermissionStatus.granted) {
        return false;
      }
    }
    return true;
  }

  static Future<(double, double)> getCurrentLocation() async {
    LocationData locationData = await _location.getLocation();
    return (locationData.latitude ?? 0.0, locationData.longitude ?? 0.0);
  }
}