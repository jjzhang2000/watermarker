import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final selectedFolderProvider = StateProvider<String?>((ref) => null);

final photosInFolderProvider = StateProvider<List<File>>((ref) {
  return [];
});

final selectedPhotoIndexProvider = StateProvider<int>((ref) => -1);

class FolderBrowser extends ConsumerWidget {
  const FolderBrowser({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedFolder = ref.watch(selectedFolderProvider);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        border: Border(
          right: BorderSide(color: Theme.of(context).dividerColor, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context),
          const Divider(height: 1),
          Expanded(
            child: selectedFolder == null
                ? _buildEmptyState(context)
                : _buildFolderInfo(context, ref, selectedFolder),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(
            Icons.folder_outlined,
            size: 20,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            '文件夹',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.folder_open_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            '选择照片文件夹',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => _pickFolder(context),
            icon: const Icon(Icons.folder),
            label: const Text('浏览...'),
          ),
        ],
      ),
    );
  }

  Widget _buildFolderInfo(
    BuildContext context,
    WidgetRef ref,
    String folderPath,
  ) {
    final photos = ref.watch(photosInFolderProvider);
    final directory = Directory(folderPath);
    final folderName = directory.path.split(Platform.pathSeparator).last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.primaryContainer.withValues(alpha: 0.3),
          ),
          child: Row(
            children: [
              Icon(
                Icons.folder,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  folderName,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${photos.length} 张照片',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: photos.isEmpty
              ? Center(
                  child: Text(
                    '文件夹中没有照片',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: photos.length,
                  itemBuilder: (context, index) {
                    return _buildPhotoListItem(context, ref, photos, index);
                  },
                ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(12),
          child: OutlinedButton.icon(
            onPressed: () => _pickFolder(context),
            icon: const Icon(Icons.folder_open, size: 18),
            label: const Text('更换文件夹'),
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoListItem(
    BuildContext context,
    WidgetRef ref,
    List<File> photos,
    int index,
  ) {
    final selectedIndex = ref.watch(selectedPhotoIndexProvider);
    final isSelected = selectedIndex == index;
    final file = photos[index];
    final fileName = file.path.split(Platform.pathSeparator).last;

    return ListTile(
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                )
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.file(
            file,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Icon(
              Icons.broken_image_outlined,
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
        ),
      ),
      title: Text(
        fileName,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall,
      ),
      selected: isSelected,
      dense: true,
      onTap: () {
        ref.read(selectedPhotoIndexProvider.notifier).state = index;
      },
    );
  }

  Future<void> _pickFolder(BuildContext context) async {}
}
