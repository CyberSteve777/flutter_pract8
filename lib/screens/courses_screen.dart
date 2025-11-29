import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/models.dart';
import '../widgets/widgets.dart';
import '../state/app_state.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  List<Course> get _visibleCourses {
    final appState = AppState.of(context);
    final role = appState.authService.currentUser?.role;
    if (role == UserRole.admin) return appState.dataService.courses;
    if (role == UserRole.teacher) {
      final teacherId = appState.authService.currentUser?.linkedTeacherId;
      return appState.dataService.courses
          .where((c) => c.teacherId == teacherId)
          .toList();
    }
    if (role == UserRole.student) {
      final studentId = appState.authService.currentUser?.linkedStudentId;
      final student = appState.dataService.students.firstWhere(
        (s) => s.id == studentId,
        orElse: () =>
            Student(id: '', name: '', email: '', enrolledCourses: const []),
      );
      return appState.dataService.courses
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
                  AppState.of(context).dataService.addCourse(newCourse);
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
    String selectedStudentId = '';
    final appState = AppState.of(context);
    final allStudents = appState.dataService.students;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Записать студента'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Курс: ${course.name}'),
              const SizedBox(height: 8),
              DropdownButton<String>(
                value: selectedStudentId.isEmpty ? null : selectedStudentId,
                hint: const Text('Выберите студента'),
                items: allStudents
                    .map(
                      (s) => DropdownMenuItem(value: s.id, child: Text(s.name)),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    selectedStudentId = value ?? '';
                  });
                },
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
                if (selectedStudentId.isNotEmpty) {
                  this.setState(() {
                    appState.dataService.enrollStudentInCourse(
                      course.id,
                      selectedStudentId,
                    );
                  });
                  context.pop();
                }
              },
              child: const Text('Записать'),
            ),
          ],
        ),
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
                AppState.of(context).dataService.deleteCourse(course.id);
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
              AppState.of(context).authService.logout();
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
              teacher: AppState.of(context).dataService.teachers.firstWhere(
                (t) => t.id == course.teacherId,
              ),
              onEnrollStudent:
                  (AppState.of(context).authService.currentUser?.role ==
                          UserRole.admin ||
                      (AppState.of(context).authService.currentUser?.role ==
                              UserRole.teacher &&
                          AppState.of(
                                context,
                              ).authService.currentUser?.linkedTeacherId ==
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
              onDelete:
                  AppState.of(context).authService.currentUser?.role ==
                      UserRole.admin
                  ? () => _deleteCourse(course)
                  : null,
            ),
          );
        },
      ),
      floatingActionButton:
          AppState.of(context).authService.currentUser?.role == UserRole.admin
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
  const CoursesContent({super.key});

  @override
  State<CoursesContent> createState() => _CoursesContentState();
}

class _CoursesContentState extends State<CoursesContent> {
  List<Course> get _visibleCourses {
    final appState = AppState.of(context);
    final role = appState.authService.currentUser?.role;
    if (role == UserRole.admin) return appState.dataService.courses;
    if (role == UserRole.teacher) {
      final teacherId = appState.authService.currentUser?.linkedTeacherId;
      return appState.dataService.courses
          .where((c) => c.teacherId == teacherId)
          .toList();
    }
    if (role == UserRole.student) {
      final studentId = appState.authService.currentUser?.linkedStudentId;
      final student = appState.dataService.students.firstWhere(
        (s) => s.id == studentId,
        orElse: () =>
            Student(id: '', name: '', email: '', enrolledCourses: const []),
      );
      return appState.dataService.courses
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
                  AppState.of(context).dataService.addCourse(newCourse);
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
    String selectedStudentId = '';
    final appState = AppState.of(context);
    final allStudents = appState.dataService.students;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Записать студента'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Курс: ${course.name}'),
              const SizedBox(height: 8),
              DropdownButton<String>(
                value: selectedStudentId.isEmpty ? null : selectedStudentId,
                hint: const Text('Выберите студента'),
                items: allStudents
                    .map(
                      (s) => DropdownMenuItem(value: s.id, child: Text(s.name)),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    selectedStudentId = value ?? '';
                  });
                },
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
                if (selectedStudentId.isNotEmpty) {
                  this.setState(() {
                    appState.dataService.enrollStudentInCourse(
                      course.id,
                      selectedStudentId,
                    );
                  });
                  context.pop();
                }
              },
              child: const Text('Записать'),
            ),
          ],
        ),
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
                AppState.of(context).dataService.deleteCourse(course.id);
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
          final teacher = AppState.of(context).dataService.teachers.firstWhere(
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
                  (AppState.of(context).authService.currentUser?.role ==
                          UserRole.admin ||
                      (AppState.of(context).authService.currentUser?.role ==
                              UserRole.teacher &&
                          AppState.of(
                                context,
                              ).authService.currentUser?.linkedTeacherId ==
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
              onDelete:
                  AppState.of(context).authService.currentUser?.role ==
                      UserRole.admin
                  ? () => _deleteCourse(course)
                  : null,
            ),
          );
        },
      ),
      floatingActionButton:
          AppState.of(context).authService.currentUser?.role == UserRole.admin
          ? FloatingActionButton(
              onPressed: _addCourse,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
