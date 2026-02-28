class PhotoExifData {
  final String make;
  final String model;
  final String dateTime;
  final String gpsLatitude;
  final String gpsLongitude;
  final String aperture;
  final String exposureTime;
  final String focalLength;
  final String iso;
  final int orientation;

  PhotoExifData({
    this.make = '',
    this.model = '',
    this.dateTime = '',
    this.gpsLatitude = '',
    this.gpsLongitude = '',
    this.aperture = '',
    this.exposureTime = '',
    this.focalLength = '',
    this.iso = '',
    this.orientation = 1,
  });

  factory PhotoExifData.empty() {
    return PhotoExifData();
  }
}
