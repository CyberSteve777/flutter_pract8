import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/data_service.dart';
import '../services/auth_service.dart';
import '../utils/ru_plural.dart';
import '../models/models.dart';
import '../state/app_state.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = AppState.of(context);
    final dataService = appState.dataService;
    final authService = appState.authService;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Образовательная система'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              authService.logout();
              context.go('/login');
            },
            tooltip: 'Выйти',
          ),
        ],
      ),
      body: _buildDashboard(context, dataService, authService),
    );
  }

  Widget _buildMenuCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
    String subtitle,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    DataService dataService,
    AuthService authService,
  ) {
    final role = authService.currentUser?.role;
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        children: [
          _buildMenuCard(
            context,
            'Студенты',
            Icons.people,
            Colors.blue,
            () => context.push('/students'),
            formatCount(
              dataService.students.length,
              'студент',
              'студента',
              'студентов',
            ),
          ),
          _buildMenuCard(
            context,
            'Курсы',
            Icons.school,
            Colors.green,
            () => context.push('/courses'),
            formatCount(dataService.courses.length, 'курс', 'курса', 'курсов'),
          ),
          if (role == UserRole.admin)
            _buildMenuCard(
              context,
              'Преподаватели',
              Icons.person,
              Colors.orange,
              () => context.push('/teachers'),
              formatCount(
                dataService.teachers.length,
                'преподаватель',
                'преподавателя',
                'преподавателей',
              ),
            ),
          _buildMenuCard(
            context,
            'Оценки',
            Icons.grade,
            Colors.purple,
            () => context.push('/grades'),
            formatCount(
              dataService.grades.length,
              'оценка',
              'оценки',
              'оценок',
            ),
          ),
        ],
      ),
    );
  }
}
