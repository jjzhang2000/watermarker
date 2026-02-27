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

final expandedFoldersProvider = StateProvider<Set<String>>((ref) => {});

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

List<FileSystemEntity> getSubFolders(String folderPath) {
  final directory = Directory(folderPath);
  if (!directory.existsSync()) return [];

  return directory.listSync().whereType<Directory>().where((dir) {
    final name = dir.path.split(Platform.pathSeparator).last;
    return !name.startsWith('.');
  }).toList();
}

List<File> getJpgFiles(String folderPath) {
  final directory = Directory(folderPath);
  if (!directory.existsSync()) return [];

  return directory.listSync().whereType<File>().where((file) {
    final ext = file.path.toLowerCase();
    return ext.endsWith('.jpg') || ext.endsWith('.jpeg');
  }).toList();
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
          Expanded(child: _buildFolderTree(context, ref)),
          _buildAddButton(context, ref),
        ],
      ),
    );
  }

  Widget _buildFolderTree(BuildContext context, WidgetRef ref) {
    final defaultFolder = getDefaultPicturesFolder();
    final customFolders = ref.watch(customFoldersProvider);

    final rootFolders = <String?>[
      defaultFolder,
      ...customFolders,
    ].whereType<String>().toList();

    if (rootFolders.isEmpty) {
      return _buildEmptyState(context);
    }

    return ListView.builder(
      itemCount: rootFolders.length,
      itemBuilder: (context, index) {
        return _buildFolderItem(
          context,
          ref,
          rootFolders[index],
          0,
          isRoot: true,
        );
      },
    );
  }

  Widget _buildFolderItem(
    BuildContext context,
    WidgetRef ref,
    String folderPath,
    int depth, {
    bool isRoot = false,
  }) {
    final expandedFolders = ref.watch(expandedFoldersProvider);
    final selectedFolder = ref.watch(selectedFolderProvider);
    final isExpanded = expandedFolders.contains(folderPath);
    final isSelected = selectedFolder == folderPath;

    final directory = Directory(folderPath);
    final folderName = isRoot
        ? directory.path.split(Platform.pathSeparator).last
        : directory.path.split(Platform.pathSeparator).last;
    final exists = directory.existsSync();

    final subFolders = exists
        ? getSubFolders(folderPath)
        : <FileSystemEntity>[];
    final hasSubFolders = subFolders.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => _selectFolder(context, ref, folderPath),
          child: Padding(
            padding: EdgeInsets.only(left: 8.0 + depth * 16.0, right: 8.0),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: hasSubFolders
                      ? IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 24,
                            minHeight: 24,
                          ),
                          icon: Icon(
                            isExpanded
                                ? Icons.keyboard_arrow_down
                                : Icons.keyboard_arrow_right,
                            size: 20,
                          ),
                          onPressed: () => _toggleExpand(ref, folderPath),
                        )
                      : null,
                ),
                const SizedBox(width: 4),
                Icon(
                  isRoot ? Icons.folder_special : Icons.folder,
                  size: 20,
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outline,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    folderName,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                      color: exists
                          ? null
                          : Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isExpanded)
          ...subFolders.map((subFolder) {
            return _buildFolderItem(context, ref, subFolder.path, depth + 1);
          }),
      ],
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

  void _toggleExpand(WidgetRef ref, String folderPath) {
    final expanded = Set<String>.from(ref.read(expandedFoldersProvider));
    if (expanded.contains(folderPath)) {
      expanded.remove(folderPath);
    } else {
      expanded.add(folderPath);
    }
    ref.read(expandedFoldersProvider.notifier).state = expanded;
  }

  void _selectFolder(BuildContext context, WidgetRef ref, String folderPath) {
    final directory = Directory(folderPath);
    if (!directory.existsSync()) return;

    final photos = getJpgFiles(folderPath);

    ref.read(selectedFolderProvider.notifier).state = folderPath;
    ref.read(photosInFolderProvider.notifier).state = photos;
    ref.read(selectedPhotoIndexProvider.notifier).state = -1;

    final expanded = Set<String>.from(ref.read(expandedFoldersProvider));
    if (!expanded.contains(folderPath)) {
      expanded.add(folderPath);
      ref.read(expandedFoldersProvider.notifier).state = expanded;
    }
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
