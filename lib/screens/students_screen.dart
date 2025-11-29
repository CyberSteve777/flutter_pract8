import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/models.dart';
import '../widgets/widgets.dart';
import '../state/app_state.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  List<Student> _visibleStudents(BuildContext context) {
    final appState = AppState.of(context);
    final dataService = appState.dataService;
    final authService = appState.authService;
    final role = authService.currentUser?.role;
    if (role == UserRole.admin) {
      return dataService.students;
    }
    if (role == UserRole.teacher) {
      final teacherId = authService.currentUser?.linkedTeacherId;
      if (teacherId == null) return [];
      final teacherCourses = dataService.courses
          .where((c) => c.teacherId == teacherId)
          .map((c) => c.id)
          .toSet();
      return dataService.students
          .where((s) => s.enrolledCourses.any(teacherCourses.contains))
          .toList();
    }
    if (role == UserRole.student) {
      final studentId = authService.currentUser?.linkedStudentId;
      return dataService.students.where((s) => s.id == studentId).toList();
    }
    return [];
  }

  void _addStudent() {
    final nameController = TextEditingController();
    final emailController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Добавить студента'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'ФИО'),
            ),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: 'Электронная почта'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              if (nameController.text.isNotEmpty &&
                  emailController.text.isNotEmpty) {
                final newStudent = Student(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text,
                  email: emailController.text,
                  enrolledCourses: [],
                );
                setState(() {
                  AppState.of(context).dataService.addStudent(newStudent);
                });
                context.pop();
              }
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
  }

  void _editStudent(Student student) {
    final nameController = TextEditingController(text: student.name);
    final emailController = TextEditingController(text: student.email);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Редактировать студента'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'ФИО'),
            ),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: 'Электронная почта'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              if (nameController.text.isNotEmpty &&
                  emailController.text.isNotEmpty) {
                final updatedStudent = Student(
                  id: student.id,
                  name: nameController.text,
                  email: emailController.text,
                  enrolledCourses: student.enrolledCourses,
                );
                setState(() {
                  AppState.of(
                    context,
                  ).dataService.updateStudent(updatedStudent);
                });
                context.pop();
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _deleteStudent(Student student) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить студента'),
        content: Text('Вы уверены, что хотите удалить ${student.name}?'),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                AppState.of(context).dataService.deleteStudent(student.id);
              });
              context.pop();
            },
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Студенты'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              AppState.of(context).authService.logout();
              context.go('/login');
            },
            tooltip: 'Выйти',
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _visibleStudents(context).length,
        itemBuilder: (context, index) {
          final student = _visibleStudents(context)[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: StudentCard(
              student: student,
              onEdit:
                  AppState.of(context).authService.currentUser?.role ==
                      UserRole.admin
                  ? () => _editStudent(student)
                  : null,
              onDelete:
                  AppState.of(context).authService.currentUser?.role ==
                      UserRole.admin
                  ? () => _deleteStudent(student)
                  : null,
            ),
          );
        },
      ),
      floatingActionButton:
          AppState.of(context).authService.currentUser?.role == UserRole.admin
          ? FloatingActionButton(
              onPressed: _addStudent,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
