import 'package:hive/hive.dart';
import '../models/workspace_model.dart';

class WorkspaceRepository {
  final Box<WorkspaceModel> _workspaceBox;

  WorkspaceRepository(this._workspaceBox);

  List<WorkspaceModel> getWorkspaces() {
    final list = _workspaceBox.values.toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  Future<void> addWorkspace(WorkspaceModel workspace) async {
    await _workspaceBox.put(workspace.id, workspace);
  }

  Future<void> renameWorkspace(String id, String newName) async {
    final workspace = _workspaceBox.get(id);
    if (workspace != null) {
      workspace.name = newName;
      await workspace.save();
    }
  }

  Future<void> deleteWorkspace(String id) async {
    await _workspaceBox.delete(id);
  }
}
