import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ActionBar extends StatelessWidget {
  const ActionBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(color: Theme.of(context).dividerColor, width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        children: [
          _buildTemplateSelector(context),
          const Spacer(),
          _buildUndoButton(context),
          const SizedBox(width: 12),
          _buildWatermarkButton(context),
          const SizedBox(width: 12),
          _buildSaveButton(context),
          const SizedBox(width: 12),
          _buildSettingsButton(context),
        ],
      ),
    );
  }

  Widget _buildTemplateSelector(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('水印模板:', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).colorScheme.outline),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('简约模板', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_drop_down,
                size: 20,
                color: Theme.of(context).colorScheme.outline,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUndoButton(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: null,
      icon: const Icon(Icons.undo, size: 18),
      label: const Text('撤销'),
    );
  }

  Widget _buildWatermarkButton(BuildContext context) {
    return FilledButton.icon(
      onPressed: null,
      icon: const Icon(Icons.water_drop_outlined, size: 18),
      label: const Text('添加水印'),
    );
  }

  Widget _buildSaveButton(BuildContext context) {
    return FilledButton.icon(
      onPressed: null,
      icon: const Icon(Icons.save_outlined, size: 18),
      label: const Text('保存'),
    );
  }

  Widget _buildSettingsButton(BuildContext context) {
    return IconButton(
      onPressed: () => context.go('/settings'),
      icon: const Icon(Icons.settings_outlined),
      tooltip: '设置',
    );
  }
}
