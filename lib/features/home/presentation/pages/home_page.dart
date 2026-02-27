import 'package:flutter/material.dart';
import 'package:photo_watermarker/features/photo/presentation/widgets/folder_browser.dart';
import 'package:photo_watermarker/features/photo/presentation/widgets/photo_thumbnail_bar.dart';
import 'package:photo_watermarker/features/photo/presentation/widgets/photo_preview.dart';
import 'package:photo_watermarker/features/photo/presentation/widgets/action_bar.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWideScreen = screenWidth >= 800;

    if (!isWideScreen) {
      return _buildMobileLayout(context);
    }

    return _buildDesktopLayout(context);
  }

  Widget _buildDesktopLayout(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          SizedBox(
            width: 250,
            child: const FolderBrowser(),
          ),
          Expanded(
            child: Column(
              children: [
                SizedBox(
                  height: 120,
                  child: const PhotoThumbnailBar(),
                ),
                const Expanded(
                  child: PhotoPreview(),
                ),
                SizedBox(
                  height: 64,
                  child: const ActionBar(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Photo Watermarker'),
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.devices,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              '请使用平板或桌面设备',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
