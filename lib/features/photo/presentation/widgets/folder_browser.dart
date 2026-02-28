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
  bool _isLoading = true;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadFolders();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadFolders() async {
    final configService = ref.read(configServiceProvider);
    var savedFolders = await configService.loadCustomFolders();

    if (savedFolders.isEmpty) {
      final defaultFolder = await getDefaultPicturesFolder();
      if (defaultFolder != null) {
        savedFolders = [defaultFolder];
        await configService.saveCustomFolders(savedFolders);
      }
    }

    if (mounted) {
      ref.read(customFoldersProvider.notifier).state = savedFolders;
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<String> _getAllVisibleFolders() {
    final customFolders = ref.read(customFoldersProvider);
    final expandedFolders = ref.read(expandedFoldersProvider);

    final allFolders = <String>[];
    for (final root in customFolders) {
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

    for (final root in customFolders) {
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

    if (customFolders.isEmpty) {
      return _buildEmptyState(context);
    }

    return ListView.builder(
      itemCount: customFolders.length,
      itemBuilder: (context, index) {
        return _buildFolderItem(context, customFolders[index], 0, isRoot: true);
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
    final folderName = folderPath.split(Platform.pathSeparator).last;
    final subFolders = getSubFolders(folderPath);
    final hasSubFolders = subFolders.isNotEmpty;

    return Column(
      children: [
        InkWell(
          onTap: () => _selectFolder(folderPath),
          child: Container(
            padding: EdgeInsets.only(left: 8.0 + depth * 16.0, right: 8.0),
            height: 36,
            color: isSelected
                ? Theme.of(context).colorScheme.primaryContainer
                : null,
            child: Row(
              children: [
                if (hasSubFolders)
                  GestureDetector(
                    onTap: () => _toggleExpand(folderPath),
                    child: Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_right,
                      size: 20,
                    ),
                  )
                else
                  const SizedBox(width: 20),
                const SizedBox(width: 4),
                Icon(
                  isExpanded ? Icons.folder_open : Icons.folder,
                  size: 20,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    folderName,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: isRoot ? FontWeight.w500 : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isExpanded)
          ...subFolders.map(
            (sub) => _buildFolderItem(context, sub.path, depth + 1),
          ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.folder_off_outlined,
            size: 48,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 8),
          Text(
            '没有图片文件夹',
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      child: ElevatedButton.icon(
        onPressed: _pickFolder,
        icon: const Icon(Icons.add),
        label: const Text('添加文件夹'),
      ),
    );
  }

  void _selectFolder(String folderPath) {
    ref.read(selectedFolderProvider.notifier).state = folderPath;
    ref.read(selectedPhotoIndexProvider.notifier).state = -1;

    final photos = getJpgFiles(folderPath);
    ref.read(photosInFolderProvider.notifier).state = photos;
  }

  void _toggleExpand(String folderPath) {
    final expanded = ref.read(expandedFoldersProvider);
    final newExpanded = Set<String>.from(expanded);
    if (newExpanded.contains(folderPath)) {
      newExpanded.remove(folderPath);
    } else {
      newExpanded.add(folderPath);
    }
    ref.read(expandedFoldersProvider.notifier).state = newExpanded;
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
