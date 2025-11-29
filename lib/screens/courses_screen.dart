import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/models.dart';
import '../services/data_service.dart';
import '../widgets/widgets.dart';
import '../services/auth_service.dart';

class CoursesScreen extends StatefulWidget {
  final DataService dataService;
  final AuthService authService;

  const CoursesScreen({
    super.key,
    required this.dataService,
    required this.authService,
  });

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  List<Course> get _visibleCourses {
    final role = widget.authService.currentUser?.role;
    if (role == UserRole.admin) return widget.dataService.courses;
    if (role == UserRole.teacher) {
      final teacherId = widget.authService.currentUser?.linkedTeacherId;
      return widget.dataService.courses
          .where((c) => c.teacherId == teacherId)
          .toList();
    }
    if (role == UserRole.student) {
      final studentId = widget.authService.currentUser?.linkedStudentId;
      final student = widget.dataService.students.firstWhere(
        (s) => s.id == studentId,
        orElse: () =>
            Student(id: '', name: '', email: '', enrolledCourses: const []),
      );
      return widget.dataService.courses
          .where((c) => student.enrolledCourses.contains(c.id))
          .toList();
    }
    return [];
  }

  void _addCourse() {
    final nameController = TextEditingController();
    final codeController = TextEditingController();
    final creditsController = TextEditingController();
    final teacherIdController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Добавить курс'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Название курса'),
            ),
            TextField(
              controller: codeController,
              decoration: const InputDecoration(labelText: 'Код курса'),
            ),
            TextField(
              controller: creditsController,
              decoration: const InputDecoration(labelText: 'Часы'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: teacherIdController,
              decoration: const InputDecoration(labelText: 'ID преподавателя'),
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
                  codeController.text.isNotEmpty) {
                final newCourse = Course(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text,
                  code: codeController.text,
                  credits: int.tryParse(creditsController.text) ?? 3,
                  teacherId: teacherIdController.text,
                );
                setState(() {
                  widget.dataService.addCourse(newCourse);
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

  void _enrollStudent(Course course) {
    final studentIdController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Записать студента'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Курс: ${course.name}'),
            TextField(
              controller: studentIdController,
              decoration: const InputDecoration(labelText: 'ID студента'),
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
              if (studentIdController.text.isNotEmpty) {
                setState(() {
                  widget.dataService.enrollStudentInCourse(
                    course.id,
                    studentIdController.text,
                  );
                });
                context.pop();
              }
            },
            child: const Text('Записать'),
          ),
        ],
      ),
    );
  }

  void _deleteCourse(Course course) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить курс'),
        content: Text('Вы уверены, что хотите удалить ${course.name}?'),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                widget.dataService.deleteCourse(course.id);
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
        title: const Text('Курсы'),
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
        itemCount: _visibleCourses.length,
        itemBuilder: (context, index) {
          final course = _visibleCourses[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: CourseCard(
              course: course,
              teacher: widget.dataService.teachers.firstWhere(
                (t) => t.id == course.teacherId,
              ),
              onEnrollStudent:
                  (widget.authService.currentUser?.role == UserRole.admin ||
                      (widget.authService.currentUser?.role ==
                              UserRole.teacher &&
                          widget.authService.currentUser?.linkedTeacherId ==
                              course.teacherId))
                  ? () => _enrollStudent(course)
                  : null,
              onEdit: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Находится в разработке...'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              onDelete: widget.authService.currentUser?.role == UserRole.admin
                  ? () => _deleteCourse(course)
                  : null,
            ),
          );
        },
      ),
      floatingActionButton:
          widget.authService.currentUser?.role == UserRole.admin
          ? FloatingActionButton(
              onPressed: _addCourse,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}

// Встраиваемый контент курсов без собственного AppBar
class CoursesContent extends StatefulWidget {
  final DataService dataService;
  final AuthService authService;

  const CoursesContent({
    super.key,
    required this.dataService,
    required this.authService,
  });

  @override
  State<CoursesContent> createState() => _CoursesContentState();
}

class _CoursesContentState extends State<CoursesContent> {
  List<Course> get _visibleCourses {
    final role = widget.authService.currentUser?.role;
    if (role == UserRole.admin) return widget.dataService.courses;
    if (role == UserRole.teacher) {
      final teacherId = widget.authService.currentUser?.linkedTeacherId;
      return widget.dataService.courses
          .where((c) => c.teacherId == teacherId)
          .toList();
    }
    if (role == UserRole.student) {
      final studentId = widget.authService.currentUser?.linkedStudentId;
      final student = widget.dataService.students.firstWhere(
        (s) => s.id == studentId,
        orElse: () =>
            Student(id: '', name: '', email: '', enrolledCourses: const []),
      );
      return widget.dataService.courses
          .where((c) => student.enrolledCourses.contains(c.id))
          .toList();
    }
    return [];
  }

  void _addCourse() {
    final nameController = TextEditingController();
    final codeController = TextEditingController();
    final creditsController = TextEditingController();
    final teacherIdController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Добавить курс'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Название курса'),
            ),
            TextField(
              controller: codeController,
              decoration: const InputDecoration(labelText: 'Код курса'),
            ),
            TextField(
              controller: creditsController,
              decoration: const InputDecoration(labelText: 'Часы'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: teacherIdController,
              decoration: const InputDecoration(labelText: 'ID преподавателя'),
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
                  codeController.text.isNotEmpty) {
                final newCourse = Course(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text,
                  code: codeController.text,
                  credits: int.tryParse(creditsController.text) ?? 3,
                  teacherId: teacherIdController.text,
                );
                setState(() {
                  widget.dataService.addCourse(newCourse);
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

  void _enrollStudent(Course course) {
    final studentIdController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Записать студента'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Курс: ${course.name}'),
            TextField(
              controller: studentIdController,
              decoration: const InputDecoration(labelText: 'ID студента'),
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
              if (studentIdController.text.isNotEmpty) {
                setState(() {
                  widget.dataService.enrollStudentInCourse(
                    course.id,
                    studentIdController.text,
                  );
                });
                context.pop();
              }
            },
            child: const Text('Записать'),
          ),
        ],
      ),
    );
  }

  void _deleteCourse(Course course) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить курс'),
        content: Text('Вы уверены, что хотите удалить ${course.name}?'),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                widget.dataService.deleteCourse(course.id);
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
      appBar: null,
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _visibleCourses.length,
        itemBuilder: (context, index) {
          final course = _visibleCourses[index];
          final teacher = widget.dataService.teachers.firstWhere(
            (t) => t.id == course.teacherId,
            orElse: () => Teacher(
              id: '',
              name: 'Неизвестно',
              email: '',
              department: '',
              position: '',
              phoneNumber: '',
              subjects: const [],
            ),
          );
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: CourseCard(
              course: course,
              teacher: teacher,
              onEnrollStudent:
                  (widget.authService.currentUser?.role == UserRole.admin ||
                      (widget.authService.currentUser?.role ==
                              UserRole.teacher &&
                          widget.authService.currentUser?.linkedTeacherId ==
                              course.teacherId))
                  ? () => _enrollStudent(course)
                  : null,
              onEdit: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Находится в разработке...'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              onDelete: widget.authService.currentUser?.role == UserRole.admin
                  ? () => _deleteCourse(course)
                  : null,
            ),
          );
        },
      ),
      floatingActionButton:
          widget.authService.currentUser?.role == UserRole.admin
          ? FloatingActionButton(
              onPressed: _addCourse,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
