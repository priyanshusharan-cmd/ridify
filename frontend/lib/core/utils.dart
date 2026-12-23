import 'package:flutter/widgets.dart';

String formatAddress(String? address) {
  if (address == null || address.isEmpty) return "Unknown";
  List<String> parts = address.split(', ');
  if (parts.length > 2) {
    return "${parts[0]}, ${parts[1]}";
  }
  return address;
}

/// First letter of a name for an avatar. Safe for empty names and emoji.
String initialOf(String? name) {
  final trimmed = (name ?? '').trim();
  return trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();
}

/// Up to two initials: "Asha Rao" becomes AR.
String initialsOf(String? name) {
  final words = (name ?? '').trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2);
  return words.isEmpty ? '?' : words.map(initialOf).join();
}

/// What a rider owes for their trip. Rides store the fare per seat.
int totalFareOf(dynamic riderDetails, {int fallback = 0}) {
  if (riderDetails is! Map || riderDetails['fare'] is! num) return fallback;
  final seats = (riderDetails['seats'] as num?) ?? 1;
  return ((riderDetails['fare'] as num) * seats).round();
}
