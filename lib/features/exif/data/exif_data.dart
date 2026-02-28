class PhotoExifData {
  final String make;
  final String model;
  final String dateTime;
  final String gpsLatitude;
  final String gpsLongitude;
  final String gpsLatitudeRef;
  final String gpsLongitudeRef;
  final String locationName;
  final String aperture;
  final String exposureTime;
  final String focalLength;
  final String iso;
  final int orientation;
  final String dimensions;

  PhotoExifData({
    this.make = '',
    this.model = '',
    this.dateTime = '',
    this.gpsLatitude = '',
    this.gpsLongitude = '',
    this.gpsLatitudeRef = '',
    this.gpsLongitudeRef = '',
    this.locationName = '',
    this.aperture = '',
    this.exposureTime = '',
    this.focalLength = '',
    this.iso = '',
    this.orientation = 1,
    this.dimensions = '',
  });

  factory PhotoExifData.empty() {
    return PhotoExifData();
  }
}
