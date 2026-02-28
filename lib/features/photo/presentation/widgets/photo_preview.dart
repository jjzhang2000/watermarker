import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:exif/exif.dart';
import 'package:image/image.dart' as img;
import 'package:photo_watermarker/features/photo/presentation/widgets/folder_browser.dart';
import 'package:photo_watermarker/features/exif/data/exif_data.dart';
import 'package:photo_watermarker/features/exif/services/geocoding_service.dart';

class PhotoPreview extends ConsumerWidget {
  const PhotoPreview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = ref.watch(photosInFolderProvider);
    final selectedIndex = ref.watch(selectedPhotoIndexProvider);

    if (selectedIndex < 0 || selectedIndex >= photos.length) {
      return _buildEmptyState(context);
    }

    final selectedPhoto = photos[selectedIndex];

    return Container(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Center(
                child: Image.file(
                  selectedPhoto,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                      _buildErrorState(context),
                ),
              ),
            ),
          ),
          _buildPhotoInfo(context, selectedPhoto),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surface,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.photo_size_select_actual_outlined,
              size: 80,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              '选择照片进行预览',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.broken_image_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            '无法加载图片',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoInfo(BuildContext context, File photo) {
    final fileName = photo.path.split(Platform.pathSeparator).last;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Theme.of(context).colorScheme.surface,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_outlined,
            size: 16,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              fileName,
              style: Theme.of(context).textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class ExifInfoPanel extends ConsumerWidget {
  const ExifInfoPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = ref.watch(photosInFolderProvider);
    final selectedIndex = ref.watch(selectedPhotoIndexProvider);

    if (selectedIndex < 0 || selectedIndex >= photos.length) {
      return _buildEmptyState(context);
    }

    final photo = photos[selectedIndex];

    return Container(
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.all(16),
      child: FutureBuilder<PhotoExifData>(
        future: _loadExifData(photo.path),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox.shrink();
          }
          if (snapshot.hasData) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [_buildExifContent(context, snapshot.data!)],
            );
          }
          return _buildEmptyState(context);
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Text(
        '无EXIF信息',
        style: TextStyle(color: Theme.of(context).colorScheme.outline),
      ),
    );
  }

  Widget _buildExifContent(BuildContext context, PhotoExifData data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (data.make.isNotEmpty) _buildExifItem(context, '品牌', data.make),
        if (data.model.isNotEmpty) _buildExifItem(context, '型号', data.model),
        if (data.dimensions.isNotEmpty)
          _buildExifItem(context, '尺寸', data.dimensions),
        if (data.dateTime.isNotEmpty)
          _buildExifItem(context, '拍摄时间', data.dateTime),
        if (data.gpsLatitude.isNotEmpty || data.gpsLongitude.isNotEmpty) ...[
          _buildExifItem(
            context,
            '拍摄地点',
            _formatLocation(
              data.gpsLatitude,
              data.gpsLongitude,
              data.gpsLatitudeRef,
              data.gpsLongitudeRef,
            ),
          ),
          if (data.locationName.isNotEmpty)
            _buildExifItem(context, '', data.locationName),
        ],
        if (data.aperture.isNotEmpty)
          _buildExifItem(context, '光圈', data.aperture),
        if (data.exposureTime.isNotEmpty)
          _buildExifItem(context, '快门', data.exposureTime),
        if (data.iso.isNotEmpty) _buildExifItem(context, 'ISO', data.iso),
        if (data.focalLength.isNotEmpty)
          _buildExifItem(context, '焦距', data.focalLength),
      ],
    );
  }

  Widget _buildExifItem(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 60,
            child: Text(
              label,
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }

  Future<PhotoExifData> _loadExifData(String path) async {
    try {
      final file = File(path);
      final bytes = await file.readAsBytes();
      final data = await readExifFromBytes(bytes);

      if (data.isEmpty) {
        return PhotoExifData.empty();
      }

      String make = '';
      String model = '';
      String dateTime = '';
      String gpsLatitude = '';
      String gpsLongitude = '';
      String gpsLatitudeRef = '';
      String gpsLongitudeRef = '';
      String aperture = '';
      String exposureTime = '';
      String focalLength = '';
      String iso = '';
      String dimensions = '';
      int orientation = 1;

      final decodedImage = img.decodeImage(bytes);
      if (decodedImage != null) {
        dimensions = '${decodedImage.width}x${decodedImage.height}';
      }

      if (data.containsKey('Image Make')) {
        make = data['Image Make']!.printable;
      }
      if (data.containsKey('Image Model')) {
        model = data['Image Model']!.printable;
      }
      if (data.containsKey('EXIF DateTimeOriginal')) {
        dateTime = _formatDateTime(data['EXIF DateTimeOriginal']!.printable);
      }
      if (data.containsKey('GPS GPSLatitude')) {
        gpsLatitude = _formatGps(data['GPS GPSLatitude']!.printable);
      }
      if (data.containsKey('GPS GPSLongitude')) {
        gpsLongitude = _formatGps(data['GPS GPSLongitude']!.printable);
      }
      if (data.containsKey('GPS GPSLatitudeRef')) {
        gpsLatitudeRef = data['GPS GPSLatitudeRef']!.printable;
      }
      if (data.containsKey('GPS GPSLongitudeRef')) {
        gpsLongitudeRef = data['GPS GPSLongitudeRef']!.printable;
      }
      if (data.containsKey('EXIF FNumber')) {
        aperture = _formatAperture(data['EXIF FNumber']!.printable);
      }
      if (data.containsKey('EXIF ExposureTime')) {
        exposureTime = _formatExposureTime(
          data['EXIF ExposureTime']!.printable,
        );
      }
      if (data.containsKey('EXIF FocalLengthIn35mmFilm')) {
        focalLength = _formatFocalLength35(
          data['EXIF FocalLengthIn35mmFilm']!.printable,
        );
      } else if (data.containsKey('EXIF FocalLength')) {
        focalLength = _formatFocalLength(data['EXIF FocalLength']!.printable);
      }
      if (data.containsKey('EXIF ISOSpeedRatings')) {
        iso = data['EXIF ISOSpeedRatings']!.printable;
      }
      if (data.containsKey('Image Orientation')) {
        orientation = data['Image Orientation']!.values.firstAsInt();
      }

      String locationName = '';
      final lat = _parseGpsCoordinate(gpsLatitude);
      final lng = _parseGpsCoordinate(gpsLongitude);

      final latValue = lat != null && gpsLatitudeRef == 'S' ? -lat : lat;
      final lngValue = lng != null && gpsLongitudeRef == 'W' ? -lng : lng;

      debugPrint(
        'GPS: lat=$latValue, lng=$lngValue (raw: $gpsLatitude, $gpsLongitude, ref: $gpsLatitudeRef, $gpsLongitudeRef)',
      );
      if (latValue != null && lngValue != null) {
        final geocodingService = GeocodingService();
        locationName =
            await geocodingService.reverseGeocode(latValue, lngValue) ?? '';
        debugPrint('Location name: $locationName');
      }

      return PhotoExifData(
        make: make,
        model: model,
        dateTime: dateTime,
        gpsLatitude: gpsLatitude,
        gpsLongitude: gpsLongitude,
        gpsLatitudeRef: gpsLatitudeRef,
        gpsLongitudeRef: gpsLongitudeRef,
        locationName: locationName,
        aperture: aperture,
        exposureTime: exposureTime,
        focalLength: focalLength,
        iso: iso,
        orientation: orientation,
        dimensions: dimensions,
      );
    } catch (e) {
      return PhotoExifData.empty();
    }
  }

  String _formatGps(String gps) {
    return gps.replaceAll('[', '').replaceAll(']', '');
  }

  String _formatLocation(
    String latitude,
    String longitude,
    String latRef,
    String lngRef,
  ) {
    final lat = _parseGpsCoordinate(latitude);
    final lng = _parseGpsCoordinate(longitude);

    if (lat == null && lng == null) {
      return '未知';
    }

    final latStr = lat != null ? _formatCoordinate(lat, latRef, true) : '?';
    final lngStr = lng != null ? _formatCoordinate(lng, lngRef, false) : '?';

    return '$latStr, $lngStr';
  }

  double? _parseGpsCoordinate(String value) {
    if (value.isEmpty) return null;

    try {
      final parts = value.split(',');
      if (parts.length >= 3) {
        final degrees = _parseFraction(parts[0].trim());
        final minutes = _parseFraction(parts[1].trim());
        final seconds = _parseFraction(parts[2].trim());

        if (degrees != null && minutes != null && seconds != null) {
          return degrees + minutes / 60 + seconds / 3600;
        }
      }
      return _parseFraction(value);
    } catch (e) {
      return null;
    }
  }

  String _formatCoordinate(double value, String ref, bool isLatitude) {
    final direction = ref.isNotEmpty
        ? ref
        : (isLatitude ? (value >= 0 ? 'N' : 'S') : (value >= 0 ? 'E' : 'W'));
    final absValue = value.abs();
    final degrees = absValue.floor();
    final minutes = ((absValue - degrees) * 60).floor();
    final seconds = ((absValue - degrees - minutes / 60) * 3600)
        .toStringAsFixed(1);

    return '$degrees°$minutes\'$seconds"$direction';
  }

  String _formatDateTime(String value) {
    final parts = value.split(' ');
    if (parts.length == 2) {
      final date = parts[0].replaceAll(':', '-');
      final time = parts[1];
      return '$date $time';
    }
    return value.replaceAll(':', '-');
  }

  String _formatAperture(String value) {
    final parsed = _parseFraction(value);
    if (parsed != null) {
      return 'f/${parsed.toStringAsFixed(1)}';
    }
    return 'f/$value';
  }

  String _formatExposureTime(String value) {
    final parsed = _parseFraction(value);
    if (parsed != null) {
      if (parsed < 1) {
        final denominator = (1 / parsed).round();
        return '1/${denominator}s';
      } else {
        return '${parsed}s';
      }
    }
    return value;
  }

  String _formatFocalLength(String value) {
    final parsed = _parseFraction(value);
    if (parsed != null) {
      return '${parsed.round()}mm';
    }
    return value;
  }

  String _formatFocalLength35(String value) {
    final parsed = _parseFraction(value);
    if (parsed != null) {
      return '${parsed.round()}mm (等效)';
    }
    return '$value (等效)';
  }

  double? _parseFraction(String value) {
    try {
      if (value.contains('/')) {
        final parts = value.split('/');
        if (parts.length == 2) {
          final numerator = double.tryParse(parts[0].trim());
          final denominator = double.tryParse(parts[1].trim());
          if (numerator != null && denominator != null && denominator != 0) {
            return numerator / denominator;
          }
        }
      }
      return double.tryParse(value);
    } catch (e) {
      return null;
    }
  }
}
