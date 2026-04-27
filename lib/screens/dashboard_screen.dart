import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/meal_entry.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/bmi_calculator.dart';
import '../services/nutrition_service.dart';
import '../theme/app_theme.dart';
import 'chat_screen.dart';
import 'profile_setup_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  UserProfile? _profile;
  double _todayCalories = 0;
  double _recommendedCalories = 0;
  String _calorieStatus = '--';
  double _calorieDifference = 0;
  double? _bmi;
  String? _bmiStatus;
  DatabaseStatus? _databaseStatus;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthService>();
    final nutrition = context.read<NutritionService>();
    final user = auth.currentUser;
    if (user == null) return;

    setState(() => _loading = true);

    final profile = await auth.getProfile(user.uid);
    final calories = await nutrition.getTodayCalories(user.uid);
    final databaseStatus = await nutrition.checkDatabaseStatus();

    if (!mounted) return;

    if (profile == null) {
      setState(() {
        _profile = null;
        _databaseStatus = databaseStatus;
        _loading = false;
      });
      return;
    }

    final bmi = BmiCalculator.calculate(profile.weightKg, profile.heightM);
    final bmiStatus = BmiCalculator.classify(bmi);
    final recommendedCalories = nutrition.getRecommendedCalories(profile);
    final comparison = nutrition.compareCalories(calories, recommendedCalories);

    setState(() {
      _profile = profile;
      _todayCalories = calories;
      _recommendedCalories = recommendedCalories;
      _calorieStatus = comparison['status']! as String;
      _calorieDifference = comparison['difference']! as double;
      _bmi = bmi;
      _bmiStatus = bmiStatus;
      _databaseStatus = databaseStatus;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;

    return Scaffold(
      drawer: NutritionDrawer(
        profile: profile,
        onProfileEdited: _load,
      ),
      body: GradientShell(
        child: Builder(
          builder: (context) => RefreshIndicator(
            onRefresh: _load,
            child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionLabel('TODAY'),
                        const SizedBox(height: 8),
                        const Text(
                          'Nutrition dashboard',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          profile == null
                              ? 'Review your daily calories, intake status, and database status in one place.'
                              : 'Track today\'s intake and compare it with your recommended calories.',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Scaffold.of(context).openDrawer(),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.16),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.menu_rounded),
                    tooltip: 'Menu',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                )
              else ...[
                _HeroSummaryCard(
                  todayCalories: _todayCalories,
                  recommendedCalories: _recommendedCalories,
                  calorieStatus: _calorieStatus,
                  calorieDifference: _calorieDifference,
                  bmi: _bmi,
                  bmiStatus: _bmiStatus,
                  healthConditions: profile?.healthConditions ?? const [],
                ),
                const SizedBox(height: 16),
                _DatabaseStatusCard(status: _databaseStatus),
                const SizedBox(height: 16),
                FrostCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Quick actions',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ChatScreen(),
                              ),
                            ).then((_) => _load());
                          },
                          icon: const Icon(Icons.chat_bubble_rounded),
                          label: const Text('Open Nutrition Chat'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const MealHistoryScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.history_rounded),
                          label: const Text('View Meal History'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            ),
          ),
        ),
      ),
    );
  }
}

class MealHistoryScreen extends StatelessWidget {
  const MealHistoryScreen({super.key});

  String _formatTime(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = value.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $suffix';
  }

  String _formatQuantity(MealEntry entry) {
    final wholeNumber = entry.quantity.truncateToDouble() == entry.quantity;
    return '${entry.quantity.toStringAsFixed(wholeNumber ? 0 : 1)} ${entry.unit}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    final nutrition = context.read<NutritionService>();
    final uid = auth.currentUser?.uid;

    if (uid == null) {
      return const Scaffold(body: Center(child: Text('Please login first.')));
    }

    return Scaffold(
      body: GradientShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.16),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            const SizedBox(height: 12),
            const Text(
              'Meal history',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Each food entry shows the estimated grams, calories, and nutrition data source used for analysis.',
              style: TextStyle(color: Colors.white70, height: 1.5),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: StreamBuilder<List<MealEntry>>(
                stream: nutrition.mealHistoryStream(uid),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return FrostCard(
                      child: Text(
                        'Meal history could not load.\n${snapshot.error}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    );
                  }

                  final meals = snapshot.data ?? const [];
                  if (meals.isEmpty) {
                    return const FrostCard(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'No meals logged yet',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Open Nutrition Chat and describe a meal such as "I ate 2 chapati and 1 cup of beans" to start building your history.',
                            style: TextStyle(
                              color: Colors.white70,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: meals.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final meal = meals[i];
                      return FrostCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    meal.food,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  _formatTime(meal.timestamp),
                                  style: const TextStyle(color: Colors.white60),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _HistoryChip(
                                  label:
                                      '${meal.calories.toStringAsFixed(0)} kcal',
                                ),
                                _HistoryChip(
                                  label: '${meal.grams.toStringAsFixed(0)} g',
                                ),
                                _HistoryChip(label: _formatQuantity(meal)),
                                _HistoryChip(label: meal.source),
                                _HistoryChip(
                                  label: nutrition.dateKeyFor(meal.timestamp),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroSummaryCard extends StatelessWidget {
  final double todayCalories;
  final double recommendedCalories;
  final String calorieStatus;
  final double calorieDifference;
  final double? bmi;
  final String? bmiStatus;
  final List<String> healthConditions;

  const _HeroSummaryCard({
    required this.todayCalories,
    required this.recommendedCalories,
    required this.calorieStatus,
    required this.calorieDifference,
    required this.bmi,
    required this.bmiStatus,
    required this.healthConditions,
  });

  @override
  Widget build(BuildContext context) {
    return FrostCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your daily summary',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _MetricTile(
                label: 'Calories today',
                value: todayCalories.toStringAsFixed(0),
              ),
              _MetricTile(
                label: 'Recommended',
                value: recommendedCalories.toStringAsFixed(0),
              ),
              _MetricTile(label: 'Intake status', value: calorieStatus),
              _MetricTile(label: 'BMI', value: bmi?.toStringAsFixed(1) ?? '--'),
              _MetricTile(label: 'BMI status', value: bmiStatus ?? '--'),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Difference from target: ${calorieDifference.toStringAsFixed(0)} kcal',
            style: const TextStyle(color: Colors.white70, height: 1.5),
          ),
          const SizedBox(height: 8),
          Text(
            healthConditions.isEmpty
                ? 'No health conditions added to your profile.'
                : 'Health conditions: ${healthConditions.join(', ')}',
            style: const TextStyle(color: Colors.white70, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _MetricTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _DatabaseStatusCard extends StatelessWidget {
  final DatabaseStatus? status;

  const _DatabaseStatusCard({required this.status});

  @override
  Widget build(BuildContext context) {
    final resolvedStatus = status;
    final color = resolvedStatus == null
        ? Colors.white
        : resolvedStatus.reachable
        ? AppTheme.success
        : AppTheme.peach;
    final title = resolvedStatus == null
        ? 'Checking Firebase'
        : resolvedStatus.reachable
        ? 'Firebase connected'
        : resolvedStatus.setupRequired
        ? 'Firebase needs setup'
        : 'Firebase unavailable';

    return FrostCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  resolvedStatus?.message ??
                      'Running connectivity checks for Firestore.',
                  style: const TextStyle(color: Colors.white70, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryChip extends StatelessWidget {
  final String label;

  const _HistoryChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class NutritionDrawer extends StatelessWidget {
  final UserProfile? profile;
  final VoidCallback onProfileEdited;

  const NutritionDrawer({super.key, required this.profile, required this.onProfileEdited});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    final nutrition = context.read<NutritionService>();

    return Drawer(
      backgroundColor: AppTheme.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.primary, AppTheme.secondary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      profile?.email.isNotEmpty == true ? profile!.email[0].toUpperCase() : 'U',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    profile?.email ?? 'User',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Nutrition Advisor',
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white10, thickness: 1, height: 1),
            const SizedBox(height: 16),
            _DrawerItem(
              icon: Icons.person_rounded,
              title: 'Edit Profile',
              onTap: () async {
                Navigator.pop(context); // Close drawer
                final updated = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProfileSetupScreen(existingProfile: profile),
                  ),
                );
                if (updated == true) {
                  onProfileEdited();
                }
              },
            ),
            _DrawerItem(
              icon: Icons.delete_sweep_rounded,
              title: 'Clear Meal History',
              color: AppTheme.peach,
              onTap: () async {
                Navigator.pop(context); // Close drawer
                final result = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: AppTheme.panel,
                    title: const Text('Clear History?', style: TextStyle(color: Colors.white)),
                    content: const Text(
                      'This will permanently delete all your logged meals. This action cannot be undone.',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel', style: TextStyle(color: Colors.white)),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Clear', style: TextStyle(color: AppTheme.peach)),
                      ),
                    ],
                  ),
                );

                if (result == true && profile != null) {
                  await nutrition.clearMealHistory(profile!.uid);
                  onProfileEdited(); // Reload dashboard stats
                }
              },
            ),
            const Spacer(),
            const Divider(color: Colors.white10, thickness: 1, height: 1),
            const SizedBox(height: 16),
            _DrawerItem(
              icon: Icons.logout_rounded,
              title: 'Sign Out',
              onTap: () {
                Navigator.pop(context);
                auth.signOut();
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? color;

  const _DrawerItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final itemColor = color ?? Colors.white;
    return ListTile(
      leading: Icon(icon, color: itemColor),
      title: Text(
        title,
        style: TextStyle(
          color: itemColor,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
    );
  }
}
