import 'package:latlong2/latlong.dart';
import 'ride_view.dart';

/// A spot someone chose, with the address shown for it.
class Place {
  const Place(this.address, this.at);
  final String address;
  final LatLng at;

  String get name => placeName(address);
  String get detail => placeDetail(address);

  bool sameSpot(Place o) => o.at.latitude == at.latitude && o.at.longitude == at.longitude;
}
