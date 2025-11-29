import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/models.dart';
import '../widgets/widgets.dart';
import '../state/app_state.dart';

class GradesScreen extends StatefulWidget {
  const GradesScreen({super.key});

  @override
  State<GradesScreen> createState() => _GradesScreenState();
}

class _GradesScreenState extends State<GradesScreen> {
  List<Grade> get _visibleGrades {
    final appState = AppState.of(context);
    final role = appState.authService.currentUser?.role;
    if (role == UserRole.admin) return appState.dataService.grades;
    if (role == UserRole.teacher) {
      final teacherId = appState.authService.currentUser?.linkedTeacherId;
      final teacherCourseIds = appState.dataService.courses
          .where((c) => c.teacherId == teacherId)
          .map((c) => c.id)
          .toSet();
      return appState.dataService.grades
          .where((g) => teacherCourseIds.contains(g.courseId))
          .toList();
    }
    if (role == UserRole.student) {
      final studentId = appState.authService.currentUser?.linkedStudentId;
      return appState.dataService.grades
          .where((g) => g.studentId == studentId)
          .toList();
    }
    return [];
  }

  void _addGrade() {
    final gradeController = TextEditingController();
    String selectedStudentId = '';
    String selectedCourseId = '';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Добавить оценку'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<String>(
                value: selectedStudentId.isEmpty ? null : selectedStudentId,
                hint: const Text('Выберите студента'),
                items: AppState.of(context).dataService.students.map((student) {
                  return DropdownMenuItem(
                    value: student.id,
                    child: Text(student.name),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedStudentId = value ?? '';
                  });
                },
              ),
              DropdownButton<String>(
                value: selectedCourseId.isEmpty ? null : selectedCourseId,
                hint: const Text('Выберите курс'),
                items: AppState.of(context).dataService.courses.map((course) {
                  return DropdownMenuItem(
                    value: course.id,
                    child: Text(course.name),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedCourseId = value ?? '';
                  });
                },
              ),
              TextField(
                controller: gradeController,
                decoration: const InputDecoration(labelText: 'Оценка (0–100)'),
                keyboardType: TextInputType.number,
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
                final grade = double.tryParse(gradeController.text);
                if (selectedStudentId.isNotEmpty &&
                    selectedCourseId.isNotEmpty &&
                    grade != null) {
                  final newGrade = Grade(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    studentId: selectedStudentId,
                    courseId: selectedCourseId,
                    grade: grade,
                    date: DateTime.now(),
                    comments: '',
                  );
                  this.setState(() {
                    AppState.of(context).dataService.addGrade(newGrade);
                  });
                  context.pop();
                }
              },
              child: const Text('Добавить'),
            ),
          ],
        ),
      ),
    );
  }

  void _editGrade(Grade grade) {
    final gradeController = TextEditingController(text: grade.grade.toString());
    final commentsController = TextEditingController(
      text: grade.comments ?? '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Редактировать оценку'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: gradeController,
              decoration: const InputDecoration(labelText: 'Оценка (0–100)'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: commentsController,
              decoration: const InputDecoration(labelText: 'Комментарий'),
              maxLines: 3,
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
              final newGrade = double.tryParse(gradeController.text);
              if (newGrade != null) {
                final updatedGrade = Grade(
                  id: grade.id,
                  studentId: grade.studentId,
                  courseId: grade.courseId,
                  grade: newGrade,
                  date: grade.date,
                  comments: commentsController.text,
                );
                setState(() {
                  AppState.of(context).dataService.updateGrade(updatedGrade);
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

  void _deleteGrade(Grade grade) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить оценку'),
        content: const Text('Вы уверены, что хотите удалить эту оценку?'),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                AppState.of(context).dataService.deleteGrade(grade.id);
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
        title: const Text('Оценки'),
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
        itemCount: _visibleGrades.length,
        itemBuilder: (context, index) {
          final grade = _visibleGrades[index];
          final student = AppState.of(context).dataService.students.firstWhere(
            (s) => s.id == grade.studentId,
            orElse: () => Student(
              id: '',
              name: 'Неизвестно',
              email: '',
              enrolledCourses: const [],
            ),
          );
          final course = AppState.of(context).dataService.courses.firstWhere(
            (c) => c.id == grade.courseId,
            orElse: () => Course(
              id: '',
              name: 'Неизвестно',
              code: '',
              credits: 0,
              teacherId: '',
            ),
          );
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GradeCard(
              grade: grade,
              student: student,
              course: course,
              onEdit:
                  (AppState.of(context).authService.currentUser?.role ==
                          UserRole.admin ||
                      (AppState.of(context).authService.currentUser?.role ==
                              UserRole.teacher &&
                          AppState.of(
                                context,
                              ).authService.currentUser?.linkedTeacherId ==
                              course.teacherId))
                  ? () => _editGrade(grade)
                  : null,
              onDelete:
                  (AppState.of(context).authService.currentUser?.role ==
                          UserRole.admin ||
                      (AppState.of(context).authService.currentUser?.role ==
                              UserRole.teacher &&
                          AppState.of(
                                context,
                              ).authService.currentUser?.linkedTeacherId ==
                              course.teacherId))
                  ? () => _deleteGrade(grade)
                  : null,
            ),
          );
        },
      ),
      floatingActionButton:
          (AppState.of(context).authService.currentUser?.role ==
                  UserRole.admin ||
              AppState.of(context).authService.currentUser?.role ==
                  UserRole.teacher)
          ? FloatingActionButton(
              onPressed: _addGrade,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
