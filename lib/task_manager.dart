import 'package:task_manager/exceptions.dart';
import 'package:task_manager/result.dart';

import 'task.dart';
import 'storage.dart';

// Kept for unit test compatibility created by `dart create` template
int calculate() => 42;

// Manages collection of tasks
class TaskManager {
  // Private list of tasks - only accessible within class
  final List<Task> _tasks = [];
  
  // Private map for quick task lookup by ID
  final Map<String, Task> _taskMap = {};
  
  // Set of task IDs for uniqueness checking
  final Set<String> _taskIds = {};
  
  // Getter for all tasks - returns unmodifiable list
  List<Task> get allTasks => List.unmodifiable(_tasks);
  
  // Getter for pending tasks only
  List<Task> get pendingTasks => 
      _tasks.where((task) => !task.isCompleted).toList();
  
  // Getter for completed tasks only
  List<Task> get completedTasks => 
      _tasks.where((task) => task.isCompleted).toList();
  
  // Add a new task
  bool addTask(Task task) {
    // Check if task ID already exists
    if (_taskIds.contains(task.id)) {
      return false; // Task ID must be unique
    }
    
    _tasks.add(task);
    _taskMap[task.id] = task;
    _taskIds.add(task.id);
    return true;
  }
  
  // Find task by ID - returns null if not found
  Task? findTaskById(String id) {
    return _taskMap[id];
  }
  
  // Remove task by ID
  bool removeTask(String id) {
    final task = _taskMap[id];
    if (task == null) {
      return false;
    }
    
    _tasks.remove(task);
    _taskMap.remove(id);
    _taskIds.remove(id);
    return true;
  }
  
  // Get tasks due within specified days
  List<Task> getTasksDueWithin(int days) {
    final deadline = DateTime.now().add(Duration(days: days));
    return _tasks.where((task) {
      final due = task.dueDate;
      return due != null && 
             due.isBefore(deadline) && 
             !task.isCompleted;
    }).toList();
  }
  
  // Count tasks by status
  Map<String, int> getTaskStats() {
    return {
      'total': _tasks.length,
      'pending': pendingTasks.length,
      'completed': completedTasks.length,
      'overdue': _tasks.where((t) => t.isOverdue()).length,
    };
  }

  //count tasks by Due Date
  Map<String, int> getTasksByDueDate() {
    final Map<String, int> dueDateCounts = {};
    for (var task in _tasks) {  
      final due = task.dueDate;
      final key = due != null ? due.toLocal().toString().split(' ')[0] : 'No due date';
      dueDateCounts[key] = (dueDateCounts[key] ?? 0) + 1;
    }
    return dueDateCounts;
  } 

   void addTaskOrThrow(Task task) {
    if (_taskIds.contains(task.id)) {
      throw DuplicateTaskException(task.id);
    }
    
    // Validate task data
    if (task.title.trim().isEmpty) {
      throw InvalidTaskDataException(
        'title', 
        'Title cannot be empty'
      );
    }
    
    _tasks.add(task);
    _taskMap[task.id] = task;
    _taskIds.add(task.id);
  }
  
  // Remove task with exception if not found
  void removeTaskOrThrow(String id) {
    if (!_taskIds.contains(id)) {
      throw TaskNotFoundException(id);
    }
    
    final task = _taskMap[id]!;
    _tasks.remove(task);
    _taskMap.remove(id);
    _taskIds.remove(id);
  }

  Task getTaskOrThrow(String id) {
    final task = _taskMap[id];
    if (task == null) {
      throw TaskNotFoundException(id);
    }
    return task;
  }

  // Add task returning Result
  Result<Task> addTaskSafe(Task task) {
    try {
      if (_taskIds.contains(task.id)) {
        return Failure(
          'Task with ID "${task.id}" already exists'
        );
      }
      
      if (task.title.trim().isEmpty) {
        return Failure('Task title cannot be empty');
      }
      
      _tasks.add(task);
      _taskMap[task.id] = task;
      _taskIds.add(task.id);
      return Success(task);
    } catch (e) {
      return Failure('Failed to add task: $e');
    }
  }
  // Remove task returning Result
  Result<String> removeTaskSafe(String id) {
    try {
      if (!_taskIds.contains(id)) {
        return Failure('Task with ID "$id" not found');
      }
      
      final task = _taskMap[id]!;
      _tasks.remove(task);
      _taskMap.remove(id);
      _taskIds.remove(id);
      return Success('Task removed successfully');
    } catch (e) {
      return Failure('Failed to remove task: $e');
    }
  }
  
  // Find task returning Result
  Result<Task> findTaskSafe(String id) {
    final task = _taskMap[id];
    if (task == null) {
      return Failure('Task with ID "$id" not found');
    }
    return Success(task);
  }

  // Update a task's fields. Returns true if updated, false if not found or invalid data.
  bool updateTask(
    String id, {
    String? title,
    String? description,
    DateTime? dueDate,
    bool? isCompleted,
  }) {
    final task = _taskMap[id];
    if (task == null) return false;

    if (title != null) {
      if (title.trim().isEmpty) return false;
      task.title = title;
    }

    if (description != null) task.description = description;
    if (dueDate != null) task.dueDate = dueDate;
    if (isCompleted != null) task.isCompleted = isCompleted;

    return true;
  }

  // Replace internal task list with provided list (validates uniqueness)
  void _setTasks(List<Task> tasks) {
    final ids = <String>{};
    for (var t in tasks) {
      if (ids.contains(t.id)) {
        throw DuplicateTaskException(t.id);
      }
      ids.add(t.id);
    }

    _tasks
      ..clear()
      ..addAll(tasks);
    _taskMap.clear();
    _taskIds.clear();
    for (var t in tasks) {
      _taskMap[t.id] = t;
      _taskIds.add(t.id);
    }
  }

  Result<Task> updateTaskSafe(String id, {String? title, String? description, DateTime? dueDate, bool? isCompleted}) {
    try {
      final task = _taskMap[id];
      if (task == null) return Failure('Task with ID "$id" not found');

      if (title != null && title.trim().isEmpty) {
        return Failure('Task title cannot be empty');
      }

      updateTask(id, title: title, description: description, dueDate: dueDate, isCompleted: isCompleted);
      return Success(_taskMap[id]!);
    } catch (e) {
      return Failure('Failed to update task: $e');
    }
  }

  List<Task> searchTasksByTitle(String q) {
    final query = q.toLowerCase();
    return _tasks.where((t) => t.title.toLowerCase().contains(query)).toList();
  }

  Future<Result<bool>> saveToFile(String path) async {
    final storage = TaskStorage(path);
    try {
      await storage.saveTasksOrThrow(_tasks);
      return Success(true);
    } on TaskException catch (e) {
      return Failure('Storage error: ${e.message}', e);
    } catch (e) {
      return Failure('Unknown error saving tasks: $e');
    }
  }

  Future<Result<List<Task>>> loadFromFile(String pathLoad) async {
    final storage = TaskStorage(pathLoad);
    try {
      final loaded = await storage.loadTasksOrThrow();
      _setTasks(loaded);
      return Success(loaded);
    } on TaskException catch (e) {
      return Failure('Storage error: ${e.message}', e);
    } catch (e) {
      return Failure('Unknown error loading tasks: $e');
    }
  }

}