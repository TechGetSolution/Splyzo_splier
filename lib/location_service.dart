import 'dart:math' as math;

import 'package:flutter/services.dart';

/// Phone ki current location ki haalat. Permission na mile to app band
/// nahi hoti: demo coordinates se kaam chalta hai aur screen par saaf
/// likha aata hai ki location demo hai.
enum LocationStatus {
  unknown,
  fetching,
  granted, // asli GPS location mil gayi
  denied, // user ne mana kiya, dobara maang sakte hain
  deniedForever, // phone settings se on karna padega
  serviceOff, // phone ki location (GPS) band hai
  unavailable, // is device/platform par location nahi mil sakti
}

class UserLocation {
  final double latitude;
  final double longitude;
  final String label;
  const UserLocation({
    required this.latitude,
    required this.longitude,
    this.label = '',
  });
}

class LocationResult {
  final LocationStatus status;
  final UserLocation? location;
  const LocationResult(this.status, [this.location]);
}

/// Do jagah ke beech ki seedhi doori km mein (haversine formula).
double haversineKm(double lat1, double lng1, double lat2, double lng2) {
  const double earthKm = 6371.0;
  final double dLat = _rad(lat2 - lat1);
  final double dLng = _rad(lng2 - lng1);
  final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_rad(lat1)) *
          math.cos(_rad(lat2)) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  return earthKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _rad(double deg) => deg * math.pi / 180.0;

/// Phone ki asli GPS location laane wala service — customer app wala hi
/// tareeka: native Android channel (MainActivity mein LocationManager),
/// koi extra plugin nahi. Channel: com.splyzo.supplier/location.
class LocationService {
  static const MethodChannel channel =
      MethodChannel('com.splyzo.supplier/location');

  LocationStatus _statusFrom(String? s) {
    switch (s) {
      case 'granted':
        return LocationStatus.granted;
      case 'denied':
        return LocationStatus.denied;
      case 'deniedForever':
        return LocationStatus.deniedForever;
      case 'serviceOff':
        return LocationStatus.serviceOff;
      default:
        return LocationStatus.unavailable;
    }
  }

  Future<LocationStatus> checkPermission() async {
    try {
      final String? s = await channel.invokeMethod<String>('checkPermission');
      return _statusFrom(s);
    } catch (_) {
      return LocationStatus.unavailable;
    }
  }

  /// OS permission maango aur current GPS location fetch karo.
  Future<LocationResult> requestAndFetch() => _fetch('requestAndFetch');

  /// Permission mili hui ho to current location lao (bina dobara maange).
  Future<LocationResult> fetchCurrent() => _fetch('fetchCurrent');

  Future<LocationResult> _fetch(String method) async {
    try {
      final Map<dynamic, dynamic>? r =
          await channel.invokeMapMethod<dynamic, dynamic>(method);
      if (r == null) return const LocationResult(LocationStatus.unavailable);
      final LocationStatus status = _statusFrom(r['status'] as String?);
      if (status != LocationStatus.granted) return LocationResult(status);
      final double lat = (r['latitude'] as num).toDouble();
      final double lng = (r['longitude'] as num).toDouble();
      return LocationResult(
        LocationStatus.granted,
        UserLocation(
          latitude: lat,
          longitude: lng,
          label: (r['label'] as String?)?.trim() ?? '',
        ),
      );
    } catch (_) {
      return const LocationResult(LocationStatus.unavailable);
    }
  }

  Future<void> openAppSettings() async {
    try {
      await channel.invokeMethod<void>('openAppSettings');
    } catch (_) {}
  }

  Future<void> openLocationSettings() async {
    try {
      await channel.invokeMethod<void>('openLocationSettings');
    } catch (_) {}
  }
}

/// Chhoti settings phone par save karne ke liye (jaise backend ka IP),
/// taaki app band karke kholne par dobara na daalna pade. Android par
/// native SharedPreferences (usi channel se), baaki jagah sirf memory.
class AppSettingsStore {
  static final Map<String, String> _memory = <String, String>{};

  Future<String?> getString(String key) async {
    try {
      final String? v = await LocationService.channel
          .invokeMethod<String>('getString', <String, dynamic>{'key': key});
      if (v != null && v.isNotEmpty) return v;
    } catch (_) {}
    return _memory[key];
  }

  Future<void> setString(String key, String value) async {
    _memory[key] = value;
    try {
      await LocationService.channel.invokeMethod<void>(
          'setString', <String, dynamic>{'key': key, 'value': value});
    } catch (_) {}
  }
}
