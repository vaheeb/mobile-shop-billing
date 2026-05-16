import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:money_management/data/models/workspace_model.dart';
import 'package:money_management/main.dart' show deleteWorkspaceData, getCurrentPrefix;
import 'package:money_management/presentation/providers/providers.dart';
import 'package:money_management/presentation/widgets/add_workspace_bottom_sheet.dart';

class ManageWorkspacesScreen extends ConsumerWidget {
  const ManageWorkspacesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspaces = ref.watch(workspaceListProvider);
    final activeId = ref.watch(activeWorkspaceProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF131521) : const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text('Manage Workspaces', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: ElevatedButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (context) => const AddWorkspaceBottomSheet(),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 60),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 8,
            shadowColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, size: 26),
              SizedBox(width: 10),
              Text('Add New Workspace', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
      body: workspaces.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.workspaces_outlined, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text('No workspaces yet', style: TextStyle(color: Colors.grey[500], fontSize: 18, fontWeight: FontWeight.w500)),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
              itemCount: workspaces.length,
              separatorBuilder: (context, i) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final ws = workspaces[i];
                final isActive = ws.id == activeId;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E2135) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: isActive
                        ? Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5), width: 1.5)
                        : null,
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (isActive ? Theme.of(context).colorScheme.primary : Colors.grey).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isActive ? Icons.workspaces_rounded : Icons.workspaces_outlined,
                          color: isActive ? Theme.of(context).colorScheme.primary : Colors.grey,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    ws.name,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (ws.isDefault) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Default',
                                      style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (isActive)
                              Text('Active', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.primary)),
                          ],
                        ),
                      ),
                      // Rename button
                      IconButton(
                        onPressed: () => _showRenameDialog(context, ref, ws),
                        icon: const Icon(Icons.edit_rounded, size: 20),
                        color: Colors.grey,
                      ),
                      // Delete button (hidden for default workspace)
                      if (!ws.isDefault)
                        IconButton(
                          onPressed: () => _showDeleteDialog(context, ref, ws, isActive),
                          icon: const Icon(Icons.delete_outline_rounded, size: 20),
                          color: Colors.red,
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  void _showRenameDialog(BuildContext context, WidgetRef ref, WorkspaceModel ws) {
    final controller = TextEditingController(text: ws.name);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E2135) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Rename Workspace'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 30,
          decoration: InputDecoration(
            counterText: '',
            labelText: 'Workspace Name',
            filled: true,
            fillColor: isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                await ref.read(workspaceListProvider.notifier).renameWorkspace(ws.id, name);
                if (context.mounted) Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref, WorkspaceModel ws, bool isActive) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E2135) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Delete Workspace'),
          ],
        ),
        content: Text(
          'Are you sure you want to delete "${ws.name}"?\n\nAll data in this workspace (transactions, categories, accounts, budgets, debts) will be permanently deleted. This cannot be undone.',
          style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[700]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              // If deleting active workspace, switch to default first
              if (isActive) {
                await ref.read(activeWorkspaceProvider.notifier).switchWorkspace('personal');
              }
              // Delete the workspace's data boxes
              final prefix = getCurrentPrefix();
              await deleteWorkspaceData(prefix, ws.id);
              // Remove from workspace list
              await ref.read(workspaceListProvider.notifier).deleteWorkspace(ws.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
