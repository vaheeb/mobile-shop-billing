import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:money_management/data/models/workspace_model.dart';
import 'package:money_management/main.dart' show openWorkspaceBoxes, getCurrentPrefix;
import 'package:money_management/presentation/providers/providers.dart';

class AddWorkspaceBottomSheet extends ConsumerStatefulWidget {
  const AddWorkspaceBottomSheet({super.key});

  @override
  ConsumerState<AddWorkspaceBottomSheet> createState() => _AddWorkspaceBottomSheetState();
}

class _AddWorkspaceBottomSheetState extends ConsumerState<AddWorkspaceBottomSheet> {
  final _nameController = TextEditingController();
  bool _isCreating = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _isCreating) return;

    // Check for duplicate names
    final existing = ref.read(workspaceListProvider);
    if (existing.any((w) => w.name.toLowerCase() == name.toLowerCase())) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('A workspace with this name already exists')),
        );
      }
      return;
    }

    setState(() => _isCreating = true);

    try {
      final id = const Uuid().v4().substring(0, 8); // Short UUID for box names
      final workspace = WorkspaceModel(
        id: id,
        name: name,
        createdAt: DateTime.now(),
      );

      // Save workspace metadata
      await ref.read(workspaceListProvider.notifier).addWorkspace(workspace);

      // Open the new workspace's empty boxes (so AccountRepository can seed defaults when switched to)
      final prefix = getCurrentPrefix();
      await openWorkspaceBoxes(prefix, id);

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create workspace: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? const Color(0xFF1E2135) : Colors.white;
    final fieldColor = isDark ? const Color(0xFF2A2E44) : Colors.grey.shade100;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey[800] : Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('New Workspace', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
                IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, color: isDark ? Colors.grey : null)),
              ],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nameController,
              autofocus: true,
              style: TextStyle(color: textColor),
              textCapitalization: TextCapitalization.words,
              maxLength: 30,
              decoration: InputDecoration(
                counterText: '',
                labelText: 'Workspace Name',
                hintText: 'e.g., Freelance, Events, Family',
                labelStyle: TextStyle(color: Colors.grey[500]),
                hintStyle: TextStyle(color: Colors.grey[600], fontSize: 14),
                filled: true,
                fillColor: fieldColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                prefixIcon: Icon(Icons.workspaces_rounded, color: Colors.grey[500]),
              ),
              onSubmitted: (_) => _create(),
            ),
            const SizedBox(height: 12),
            Text(
              'Each workspace has its own transactions, categories, accounts, budgets, and debts.',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isCreating ? null : _create,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: _isCreating
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Create Workspace', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
