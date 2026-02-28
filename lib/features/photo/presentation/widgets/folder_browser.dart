import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:photo_watermarker/core/services/config_service.dart';

final selectedFolderProvider = StateProvider<String?>((ref) => null);

final photosInFolderProvider = StateProvider<List<File>>((ref) {
  return [];
});

final selectedPhotoIndexProvider = StateProvider<int>((ref) => -1);

final customFoldersProvider = StateProvider<List<String>>((ref) => []);

final expandedFoldersProvider = StateProvider<Set<String>>((ref) => {});

final allFoldersProvider = Provider<List<String>>((ref) {
  return [];
});

final configServiceProvider = Provider<ConfigService>((ref) => ConfigService());

Future<String?> getDefaultPicturesFolder() async {
  if (Platform.isWindows) {
    final result = await Process.run('powershell', [
      '-Command',
      "[Environment]::GetFolderPath('MyPictures')",
    ]);
    if (result.exitCode == 0) {
      final path = (result.stdout as String).trim();
      if (path.isNotEmpty && Directory(path).existsSync()) {
        return path;
      }
    }
  }

  final home =
      Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
  if (home == null) return null;

  String picturesPath;
  if (Platform.isWindows) {
    picturesPath = '$home\\Pictures';
  } else if (Platform.isMacOS) {
    picturesPath = '$home/Pictures';
  } else if (Platform.isLinux) {
    final xdgPictures = Platform.environment['XDG_PICTURES_DIR'];
    if (xdgPictures != null && Directory(xdgPictures).existsSync()) {
      return xdgPictures;
    }
    picturesPath = '$home/Pictures';
  } else {
    return null;
  }

  if (Directory(picturesPath).existsSync()) {
    return picturesPath;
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

List<String> flattenFolders(String rootPath, Set<String> expandedFolders) {
  final result = <String>[];
  void traverse(String path) {
    result.add(path);
    if (expandedFolders.contains(path)) {
      final subFolders = getSubFolders(path);
      for (final sub in subFolders) {
        traverse(sub.path);
      }
    }
  }

  traverse(rootPath);
  return result;
}

class FolderBrowser extends ConsumerStatefulWidget {
  const FolderBrowser({super.key});

  @override
  ConsumerState<FolderBrowser> createState() => _FolderBrowserState();
}

class _FolderBrowserState extends ConsumerState<FolderBrowser> {
  String? _defaultFolder;
  bool _isLoading = true;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadDefaultFolder();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadDefaultFolder() async {
    final folder = await getDefaultPicturesFolder();

    final configService = ref.read(configServiceProvider);
    final savedFolders = await configService.loadCustomFolders();

    if (mounted) {
      ref.read(customFoldersProvider.notifier).state = savedFolders;
      setState(() {
        _defaultFolder = folder;
        _isLoading = false;
      });
    }
  }

  List<String> _getAllVisibleFolders() {
    final customFolders = ref.read(customFoldersProvider);
    final expandedFolders = ref.read(expandedFoldersProvider);

    final rootFolders = <String?>[
      _defaultFolder,
      ...customFolders,
    ].whereType<String>().toList();

    final allFolders = <String>[];
    for (final root in rootFolders) {
      allFolders.addAll(flattenFolders(root, expandedFolders));
    }
    return allFolders;
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;

    final allFolders = _getAllVisibleFolders();
    final selectedFolder = ref.read(selectedFolderProvider);
    final currentIndex = selectedFolder != null
        ? allFolders.indexOf(selectedFolder)
        : -1;

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      if (currentIndex < allFolders.length - 1) {
        _selectFolder(allFolders[currentIndex + 1]);
      } else if (allFolders.isNotEmpty) {
        _selectFolder(allFolders[0]);
      }
    } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (currentIndex > 0) {
        _selectFolder(allFolders[currentIndex - 1]);
      } else if (allFolders.isNotEmpty) {
        _selectFolder(allFolders[allFolders.length - 1]);
      }
    } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      if (selectedFolder != null) {
        final expanded = ref.read(expandedFoldersProvider);
        if (!expanded.contains(selectedFolder)) {
          final subFolders = getSubFolders(selectedFolder);
          if (subFolders.isNotEmpty) {
            _toggleExpand(selectedFolder);
          }
        } else {
          final subFolders = getSubFolders(selectedFolder);
          if (subFolders.isNotEmpty) {
            final newAllFolders = _getAllVisibleFolders();
            final newIndex = newAllFolders.indexOf(selectedFolder);
            if (newIndex >= 0 && newIndex < newAllFolders.length - 1) {
              _selectFolder(newAllFolders[newIndex + 1]);
            }
          }
        }
      }
    } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      if (selectedFolder != null) {
        final expanded = ref.read(expandedFoldersProvider);
        if (expanded.contains(selectedFolder)) {
          _toggleExpand(selectedFolder);
        } else {
          final parentPath = _findParentFolder(selectedFolder);
          if (parentPath != null) {
            _selectFolder(parentPath);
          }
        }
      }
    }
  }

  String? _findParentFolder(String folderPath) {
    final expanded = ref.read(expandedFoldersProvider);
    final customFolders = ref.read(customFoldersProvider);

    final rootFolders = <String?>[
      _defaultFolder,
      ...customFolders,
    ].whereType<String>().toList();

    String? findParent(String current, String target) {
      if (current == target) return null;

      final subFolders = getSubFolders(current);
      for (final sub in subFolders) {
        if (sub.path == target) {
          return current;
        }
        if (expanded.contains(sub.path)) {
          final result = findParent(sub.path, target);
          if (result != null) return result;
        }
      }
      return null;
    }

    for (final root in rootFolders) {
      if (root == folderPath) continue;
      final result = findParent(root, folderPath);
      if (result != null) return result;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: KeyboardListener(
              focusNode: _focusNode,
              onKeyEvent: _handleKeyEvent,
              child: _buildFolderTree(context),
            ),
          ),
          _buildAddButton(context),
        ],
      ),
    );
  }

  Widget _buildFolderTree(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final customFolders = ref.watch(customFoldersProvider);

    final rootFolders = <String?>[
      _defaultFolder,
      ...customFolders,
    ].whereType<String>().toList();

    if (rootFolders.isEmpty) {
      return _buildEmptyState(context);
    }

    return ListView.builder(
      itemCount: rootFolders.length,
      itemBuilder: (context, index) {
        return _buildFolderItem(context, rootFolders[index], 0, isRoot: true);
      },
    );
  }

  Widget _buildFolderItem(
    BuildContext context,
    String folderPath,
    int depth, {
    bool isRoot = false,
  }) {
    final expandedFolders = ref.watch(expandedFoldersProvider);
    final selectedFolder = ref.watch(selectedFolderProvider);
    final isExpanded = expandedFolders.contains(folderPath);
    final isSelected = selectedFolder == folderPath;

    final directory = Directory(folderPath);
    final folderName = directory.path.split(Platform.pathSeparator).last;
    final exists = directory.existsSync();

    final subFolders = exists
        ? getSubFolders(folderPath)
        : <FileSystemEntity>[];
    final hasSubFolders = subFolders.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => _selectFolder(folderPath),
          child: Container(
            color: isSelected
                ? Theme.of(
                    context,
                  ).colorScheme.primaryContainer.withValues(alpha: 0.3)
                : null,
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
                          onPressed: () => _toggleExpand(folderPath),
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
            return _buildFolderItem(context, subFolder.path, depth + 1);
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

  Widget _buildAddButton(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      alignment: Alignment.centerRight,
      child: FloatingActionButton.small(
        onPressed: _pickFolder,
        child: const Icon(Icons.add),
      ),
    );
  }

  void _toggleExpand(String folderPath) {
    final expanded = Set<String>.from(ref.read(expandedFoldersProvider));
    if (expanded.contains(folderPath)) {
      expanded.remove(folderPath);
    } else {
      expanded.add(folderPath);
    }
    ref.read(expandedFoldersProvider.notifier).state = expanded;
  }

  void _selectFolder(String folderPath) {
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

  Future<void> _pickFolder() async {
    final result = await FilePicker.platform.getDirectoryPath();
    if (result != null && mounted) {
      final customFolders = ref.read(customFoldersProvider);
      if (!customFolders.contains(result)) {
        final newFolders = [...customFolders, result];
        ref.read(customFoldersProvider.notifier).state = newFolders;

        final configService = ref.read(configServiceProvider);
        await configService.saveCustomFolders(newFolders);
      }
      _selectFolder(result);
    }
  }
}
