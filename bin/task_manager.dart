// Main entry point for Task Manager application

import 'dart:io';

import 'package:task_manager/exceptions.dart';
import 'package:task_manager/result.dart';
import 'package:task_manager/storage.dart';
import 'package:task_manager/task.dart';
import 'package:task_manager/task_manager.dart';

/*
void main(List<String> arguments) {
  // Display welcome message
  print('Welcome to Task Manager CLI!');
  print('Dart version: ${getDartVersion()}');
  
  // Initialize application
  runApp();
}*/

// Make main async to use await
Future<void> main(List<String> arguments) async {
  print('Welcome to Task Manager CLI!');
  await runApp();
}

// Returns Dart runtime version information
String getDartVersion() {
  return 'Dart ${Platform.version.split(' ')[0]}';
}

// Main application logic
Future<void> runApp() async {
  final manager = TaskManager();

  String readLine([String prompt = '']) {
    if (prompt.isNotEmpty) stdout.write(prompt);
    return stdin.readLineSync(encoding: SystemEncoding()) ?? '';
  }

  // Read a single line but preserve leading/trailing spaces (for titles)
  String readLineRaw([String prompt = '']) {
    if (prompt.isNotEmpty) stdout.write(prompt);
    return stdin.readLineSync(encoding: SystemEncoding()) ?? '';
  }

  // Read multiline input. Finish by entering a single dot (.) on its own line.
  String readMultiline(String prompt) {
    stdout.writeln(prompt);
    stdout.writeln('(Enter a single dot "." on a line to finish)');
    final lines = <String>[];
    while (true) {
      final line = stdin.readLineSync(encoding: SystemEncoding());
      if (line == null) break;
      if (line.trim() == '.') break;
      lines.add(line);
    }
    return lines.join('\n');
  }

  // Optional multiline for edits: return null to keep, '' to set empty, or text.
  String? readOptionalMultiline(String prompt) {
    stdout.writeln(prompt);
    stdout.writeln('(Leave empty to keep current, enter "." alone to set empty, otherwise type lines and finish with ".")');
    final first = stdin.readLineSync(encoding: SystemEncoding());
    if (first == null) return null;
    if (first.trim() == '') return null; // keep
    if (first.trim() == '.') return '';
    final lines = <String>[first];
    while (true) {
      final line = stdin.readLineSync(encoding: SystemEncoding());
      if (line == null) break;
      if (line.trim() == '.') break;
      lines.add(line);
    }
    return lines.join('\n');
  }

  void printMenu() {
    print('\n=== Task Manager ===');
    print('1) Add Task');
    print('2) Edit Task');
    print('3) Search Tasks by Title');
    print('4) Delete Task');
    print('5) Save Tasks to JSON');
    print('6) Load Tasks from JSON');
    print('7) View All Tasks');
    print('0) Exit');
  }

  bool running = true;
  while (running) {
    printMenu();
    final choice = readLine('Select option: ');
    switch (choice) {
      case '1':
        // Add Task
        final id = readLineRaw('Enter id: ');
        final title = readLineRaw('Enter title: ');
        final desc = readMultiline('Enter description (optional):');
        final dueRaw = readLine('Enter due date (YYYY-MM-DD) or leave empty: ');
        DateTime? due;
        if (dueRaw.isNotEmpty) {
          try {
            due = DateTime.parse(dueRaw);
          } catch (_) {
            print('Invalid date format, ignoring due date.');
          }
        }

        final resAdd = manager.addTaskSafe(Task(id: id, title: title, description: desc, dueDate: due));
        if (resAdd is Success<Task>) print('Task added: ${resAdd.value}');
        else if (resAdd is Failure<Task>) print('Add failed: ${resAdd.error}');
        break;

      case '2':
        // Edit Task
        final id = readLineRaw('Enter task id to edit: ');
        final existing = manager.findTaskSafe(id);
        if (existing is Failure<Task>) {
          print('Task not found: ${existing}');
          break;
        }

        final titleRaw = readLineRaw('New title (leave empty to keep): ');
        final title = titleRaw.trim().isEmpty ? null : titleRaw;
        final descOpt = readOptionalMultiline('New description (leave empty to keep):');
        final dueRaw = readLine('New due date (YYYY-MM-DD) leave empty to keep/remove: ');
        DateTime? due;
        if (dueRaw.isNotEmpty) {
          try {
            due = DateTime.parse(dueRaw);
          } catch (_) {
            print('Invalid date format, skipping due date update.');
            due = null;
          }
        }
        final upd = manager.updateTaskSafe(
          id,
          title: title,
          description: descOpt,
          dueDate: dueRaw.isEmpty ? null : due,
        );
        if (upd is Success<Task>) print('Updated: ${upd.value}');
        else if (upd is Failure<Task>) print('Update failed: ${upd.error}');
        break;

      case '3':
        // Search
        final q = readLine('Enter title query: ');
        final found = manager.searchTasksByTitle(q);
        if (found.isEmpty) print('No tasks found matching "$q"');
        else {
          print('Found ${found.length} task(s):');
          for (var t in found) print(' - $t');
        }
        break;

      case '7':
        // View all
        final all = manager.allTasks;
        if (all.isEmpty) print('No tasks available.');
        else {
          print('All tasks (${all.length}):');
          for (var t in all) print(' - $t');
        }
        break;

      case '4':
        // Delete
        final id = readLine('Enter id to delete: ');
        final rem = manager.removeTaskSafe(id);
        if (rem is Success<String>) print('Removed: ${rem.value}');
        else if (rem is Failure<String>) print('Remove failed: ${rem.error}');
        break;

      case '5':
        // Save directly to tasks.json (no prompt)
        final path = 'tasks.json';
        print('Saving to $path...');
        final save = await manager.saveToFile(path);
        if (save is Success<bool>) print('Saved to $path');
        else if (save is Failure<bool>) print('Save failed: ${save.error}');
        break;

      case '6':
        // Load directly from tasks.json (no prompt)
        final pathLoad = 'tasks.json';
        print('Loading from $pathLoad...');
        try {
          final load = await manager.loadFromFile(pathLoad);
          if (load is Success<List<Task>>) {
            print('Loaded ${manager.allTasks.length} tasks');
          } else if (load is Failure<List<Task>>) {
            print('Load failed: ${load.error}');
          }
        } catch (e) {
          print('Unexpected error during load: $e');
        }
        break;

      case '0':
        running = false;
        break;

      default:
        print('Unknown option: $choice');
    }
  }
  print('Exiting Task Manager.');
}