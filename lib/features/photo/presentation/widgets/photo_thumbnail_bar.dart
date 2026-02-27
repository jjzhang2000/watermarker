import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_watermarker/features/photo/presentation/widgets/folder_browser.dart';

class PhotoThumbnailBar extends ConsumerStatefulWidget {
  const PhotoThumbnailBar({super.key});

  @override
  ConsumerState<PhotoThumbnailBar> createState() => _PhotoThumbnailBarState();
}

class _PhotoThumbnailBarState extends ConsumerState<PhotoThumbnailBar> {
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;

    final photos = ref.read(photosInFolderProvider);
    if (photos.isEmpty) return;

    final currentIndex = ref.read(selectedPhotoIndexProvider);

    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      if (currentIndex < photos.length - 1) {
        ref.read(selectedPhotoIndexProvider.notifier).state = currentIndex + 1;
        _scrollToIndex(currentIndex + 1);
      } else if (photos.isNotEmpty) {
        ref.read(selectedPhotoIndexProvider.notifier).state = 0;
        _scrollToIndex(0);
      }
    } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      if (currentIndex > 0) {
        ref.read(selectedPhotoIndexProvider.notifier).state = currentIndex - 1;
        _scrollToIndex(currentIndex - 1);
      } else if (photos.isNotEmpty) {
        ref.read(selectedPhotoIndexProvider.notifier).state = photos.length - 1;
        _scrollToIndex(photos.length - 1);
      }
    }
  }

  void _scrollToIndex(int index) {
    if (!_scrollController.hasClients) return;
    final offset =
        index * 88.0 - _scrollController.position.viewportDimension / 2 + 44;
    _scrollController.animateTo(
      offset.clamp(0.0, _scrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final photos = ref.watch(photosInFolderProvider);
    final selectedIndex = ref.watch(selectedPhotoIndexProvider);

    if (photos.isEmpty) {
      return _buildEmptyState(context);
    }

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor, width: 1),
        ),
      ),
      child: KeyboardListener(
        focusNode: _focusNode,
        onKeyEvent: _handleKeyEvent,
        child: Focus(
          focusNode: _focusNode,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Text(
                  '照片列表',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: photos.length,
                  itemBuilder: (context, index) {
                    return _buildThumbnail(
                      context,
                      photos,
                      index,
                      selectedIndex,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor, width: 1),
        ),
      ),
      child: Center(
        child: Text(
          '请先选择包含照片的文件夹',
          style: TextStyle(color: Theme.of(context).colorScheme.outline),
        ),
      ),
    );
  }

  Widget _buildThumbnail(
    BuildContext context,
    List<File> photos,
    int index,
    int selectedIndex,
  ) {
    final isSelected = index == selectedIndex;
    final file = photos[index];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: InkWell(
        onTap: () {
          ref.read(selectedPhotoIndexProvider.notifier).state = index;
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outlineVariant,
              width: isSelected ? 3 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.file(
              file,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: Theme.of(context).colorScheme.surfaceContainerHigh,
                child: Icon(
                  Icons.broken_image_outlined,
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
