import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_watermarker/features/photo/presentation/widgets/folder_browser.dart';
import 'package:photo_watermarker/core/services/config_service.dart';

class LibrarySettingsPage extends ConsumerWidget {
  const LibrarySettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customFolders = ref.watch(customFoldersProvider);
    final configService = ref.read(configServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('图片库'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/settings'),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: customFolders.isEmpty
                ? _buildEmptyState(context)
                : _buildFolderList(context, ref, customFolders),
          ),
          _buildDefaultFolderCard(context, ref, configService),
          const SizedBox(height: 8),
          _buildAddButton(context, ref),
        ],
      ),
    );
  }

  Widget _buildDefaultFolderCard(BuildContext context, WidgetRef ref, ConfigService configService) {
    return FutureBuilder<String?>(
      future: configService.getDefaultFolder(),
      builder: (context, snapshot) {
        final defaultFolder = snapshot.data;

        if (defaultFolder == null) {
          return const SizedBox.shrink();
        }

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: ListTile(
            leading: const Icon(Icons.star_outline),
            title: const Text('默认文件夹'),
            subtitle: Text(defaultFolder),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _removeDefaultFolder(context, ref, configService),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.folder_off_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            '没有添加自定义文件夹',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.outline,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            '点击下方按钮添加图片文件夹',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.outline,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildFolderList(
    BuildContext context,
    WidgetRef ref,
    List<String> folders,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: folders.length,
      itemBuilder: (context, index) {
        final folder = folders[index];
        return _buildFolderItem(context, ref, folder, index);
      },
    );
  }

  Widget _buildFolderItem(
    BuildContext context,
    WidgetRef ref,
    String folderPath,
    int index,
  ) {
    final directory = Directory(folderPath);
    final folderName = folderPath.split(Platform.pathSeparator).last;
    final exists = directory.existsSync();

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: ListTile(
        leading: Icon(
          Icons.folder,
          color: exists
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.error,
        ),
        title: Text(
          folderName,
          style: TextStyle(
            color: exists ? null : Theme.of(context).colorScheme.error,
          ),
        ),
        subtitle: Text(
          folderPath,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _removeFolder(context, ref, folderPath),
        ),
      ),
    );
  }

  Widget _buildAddButton(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: ElevatedButton.icon(
        onPressed: () => _addFolder(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('添加文件夹'),
      ),
    );
  }

  Future<void> _addFolder(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.getDirectoryPath();
    if (result != null) {
      final customFolders = ref.read(customFoldersProvider);
      if (!customFolders.contains(result)) {
        final newFolders = [...customFolders, result];
        ref.read(customFoldersProvider.notifier).state = newFolders;

        final configService = ref.read(configServiceProvider);
        await configService.saveCustomFolders(newFolders);
    }
  }

  Future<void> _removeDefaultFolder(
    BuildContext context,
    WidgetRef ref,
    ConfigService configService,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('确定要移除默认文件夹吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await configService.saveDefaultFolder(null);
    }
  }
}
  }

  Future<void> _removeFolder(
    BuildContext context,
    WidgetRef ref,
    String folderPath,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要从图片库中移除此文件夹吗？\n$folderPath'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final customFolders = ref.read(customFoldersProvider);
      final newFolders = customFolders.where((f) => f != folderPath).toList();
      ref.read(customFoldersProvider.notifier).state = newFolders;

      final configService = ref.read(configServiceProvider);
      await configService.saveCustomFolders(newFolders);

      if (ref.read(selectedFolderProvider) == folderPath) {
        ref.read(selectedFolderProvider.notifier).state = null;
        ref.read(photosInFolderProvider.notifier).state = [];
        ref.read(selectedPhotoIndexProvider.notifier).state = -1;
      }
    }
  }
}
