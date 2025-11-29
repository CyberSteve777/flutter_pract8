import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/models.dart';
import '../services/data_service.dart';
import '../widgets/widgets.dart';
import '../services/auth_service.dart';

class StudentsScreen extends StatefulWidget {
  final DataService dataService;
  final AuthService authService;

  const StudentsScreen({
    super.key,
    required this.dataService,
    required this.authService,
  });

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  List<Student> get _visibleStudents {
    final role = widget.authService.currentUser?.role;
    if (role == UserRole.admin) {
      return widget.dataService.students;
    }
    if (role == UserRole.teacher) {
      final teacherId = widget.authService.currentUser?.linkedTeacherId;
      if (teacherId == null) return [];
      final teacherCourses = widget.dataService.courses
          .where((c) => c.teacherId == teacherId)
          .map((c) => c.id)
          .toSet();
      return widget.dataService.students
          .where((s) => s.enrolledCourses.any(teacherCourses.contains))
          .toList();
    }
    if (role == UserRole.student) {
      final studentId = widget.authService.currentUser?.linkedStudentId;
      return widget.dataService.students
          .where((s) => s.id == studentId)
          .toList();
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
                  widget.dataService.addStudent(newStudent);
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
                  widget.dataService.updateStudent(updatedStudent);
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
                widget.dataService.deleteStudent(student.id);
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
              widget.authService.logout();
              context.go('/login');
            },
            tooltip: 'Выйти',
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _visibleStudents.length,
        itemBuilder: (context, index) {
          final student = _visibleStudents[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: StudentCard(
              student: student,
              onEdit: widget.authService.currentUser?.role == UserRole.admin
                  ? () => _editStudent(student)
                  : null,
              onDelete: widget.authService.currentUser?.role == UserRole.admin
                  ? () => _deleteStudent(student)
                  : null,
            ),
          );
        },
      ),
      floatingActionButton:
          widget.authService.currentUser?.role == UserRole.admin
          ? FloatingActionButton(
              onPressed: _addStudent,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
