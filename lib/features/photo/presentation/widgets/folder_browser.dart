import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';

final selectedFolderProvider = StateProvider<String?>((ref) => null);

final photosInFolderProvider = StateProvider<List<File>>((ref) {
  return [];
});

final selectedPhotoIndexProvider = StateProvider<int>((ref) => -1);

final customFoldersProvider = StateProvider<List<String>>((ref) => []);

String? getDefaultPicturesFolder() {
  final home =
      Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
  if (home == null) return null;

  if (Platform.isWindows) {
    return '$home\\Pictures';
  } else if (Platform.isMacOS) {
    return '$home/Pictures';
  } else if (Platform.isLinux) {
    return '$home/Pictures';
  }
  return null;
}

class FolderBrowser extends ConsumerWidget {
  const FolderBrowser({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          Expanded(child: _buildFolderList(context, ref)),
          _buildAddButton(context, ref),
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

  Widget _buildFolderList(BuildContext context, WidgetRef ref) {
    final defaultFolder = getDefaultPicturesFolder();
    final customFolders = ref.watch(customFoldersProvider);
    final selectedFolder = ref.watch(selectedFolderProvider);

    final allFolders = <String?>[
      defaultFolder,
      ...customFolders,
    ].whereType<String>().toList();

    if (allFolders.isEmpty) {
      return _buildEmptyState(context);
    }

    return ListView.builder(
      itemCount: allFolders.length,
      itemBuilder: (context, index) {
        final folder = allFolders[index];
        final isSelected = selectedFolder == folder;
        final isDefault = folder == defaultFolder;

        return _buildFolderItem(context, ref, folder, isSelected, isDefault);
      },
    );
  }

  Widget _buildFolderItem(
    BuildContext context,
    WidgetRef ref,
    String folderPath,
    bool isSelected,
    bool isDefault,
  ) {
    final directory = Directory(folderPath);
    final folderName = directory.path.split(Platform.pathSeparator).last;
    final exists = directory.existsSync();

    return ListTile(
      leading: Icon(
        isDefault ? Icons.folder_special : Icons.folder,
        color: isSelected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.outline,
      ),
      title: Text(
        folderName,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      subtitle: Text(
        exists ? '点击查看照片' : '文件夹不存在',
        style: TextStyle(
          color: exists
              ? Theme.of(context).colorScheme.outline
              : Theme.of(context).colorScheme.error,
          fontSize: 12,
        ),
      ),
      selected: isSelected,
      dense: true,
      onTap: () => _selectFolder(context, ref, folderPath),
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
            '没有可用的文件夹',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(12),
      alignment: Alignment.centerRight,
      child: FloatingActionButton.small(
        onPressed: () => _pickFolder(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _selectFolder(BuildContext context, WidgetRef ref, String folderPath) {
    final directory = Directory(folderPath);
    if (!directory.existsSync()) return;

    final imageExtensions = ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp'];
    final photos = directory.listSync().whereType<File>().where((file) {
      final ext = file.path.toLowerCase();
      return imageExtensions.any((e) => ext.endsWith(e));
    }).toList();

    ref.read(selectedFolderProvider.notifier).state = folderPath;
    ref.read(photosInFolderProvider.notifier).state = photos;
    ref.read(selectedPhotoIndexProvider.notifier).state = -1;
  }

  Future<void> _pickFolder(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.getDirectoryPath();
    if (result != null && context.mounted) {
      final customFolders = ref.read(customFoldersProvider);
      if (!customFolders.contains(result)) {
        ref.read(customFoldersProvider.notifier).state = [
          ...customFolders,
          result,
        ];
      }
      _selectFolder(context, ref, result);
    }
  }
}
