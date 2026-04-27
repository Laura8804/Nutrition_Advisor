import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class ProfileSetupScreen extends StatefulWidget {
  final UserProfile? existingProfile;

  const ProfileSetupScreen({super.key, this.existingProfile});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  static const Map<String, String> _healthConditionLabels = {
    'diabetes': 'Diabetes',
    'hypertension': 'Hypertension',
    'ulcers': 'Ulcers',
  };

  final _formKey = GlobalKey<FormState>();

  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  String _gender = 'female';
  late final Map<String, bool> _healthConditions = {
    for (final key in _healthConditionLabels.keys) key: false,
  };
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.existingProfile;
    if (profile != null) {
      _ageController.text = profile.age.toString();
      _weightController.text = profile.weightKg.toString();
      _heightController.text = profile.heightM.toString();
      _gender = profile.gender;
      final savedConditions = profile.healthConditions
          .map((condition) => condition.toLowerCase())
          .toSet();
      for (final key in _healthConditions.keys) {
        _healthConditions[key] = savedConditions.contains(key);
      }
    }
  }

  @override
  void dispose() {
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    final user = auth.currentUser;
    if (user == null) return;

    final conditions = _healthConditions.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList(growable: false);

    final profile = UserProfile(
      uid: user.uid,
      email: user.email ?? '',
      age: int.parse(_ageController.text.trim()),
      weightKg: double.parse(_weightController.text.trim()),
      heightM: double.parse(_heightController.text.trim()),
      gender: _gender,
      healthConditions: conditions,
    );

    setState(() => _saving = true);
    try {
      await auth.saveProfile(profile);
      if (!mounted) return;
      
      if (widget.existingProfile != null) {
        Navigator.of(context).pop(true);
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AppRoot()),
          (route) => false,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to save profile: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientShell(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: SingleChildScrollView(
              child: FrostCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.existingProfile != null ? 'Edit your profile' : 'Set up your profile',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.existingProfile != null 
                            ? 'Update your measurements and health conditions to keep calorie summaries and advice accurate.'
                            : 'We use this to make calorie summaries and nutrition advice more relevant to you.',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _ageController,
                        decoration: const InputDecoration(labelText: 'Age'),
                        keyboardType: TextInputType.number,
                        validator: (v) => (v == null || int.tryParse(v) == null)
                            ? 'Enter valid age'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _weightController,
                        decoration: const InputDecoration(
                          labelText: 'Weight (kg)',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (v) =>
                            (v == null || double.tryParse(v) == null)
                            ? 'Enter valid weight'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _heightController,
                        decoration: const InputDecoration(
                          labelText: 'Height (m)',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (v) {
                          final parsed = double.tryParse(v ?? '');
                          if (parsed == null || parsed <= 0) {
                            return 'Enter valid height';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _gender,
                        decoration: const InputDecoration(labelText: 'Gender'),
                        dropdownColor: Colors.white,
                        items: const [
                          DropdownMenuItem(
                            value: 'female',
                            child: Text('Female'),
                          ),
                          DropdownMenuItem(value: 'male', child: Text('Male')),
                        ],
                        onChanged: (v) =>
                            setState(() => _gender = v ?? 'female'),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Health conditions',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Toggle any condition that applies. Ulcers is handled the same way as Diabetes and Hypertension.',
                        style: TextStyle(color: Colors.white60, height: 1.4),
                      ),
                      const SizedBox(height: 10),
                      ..._healthConditionLabels.entries.map((entry) {
                        final key = entry.key;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _ConditionTile(
                            title: entry.value,
                            value: _healthConditions[key] ?? false,
                            onChanged: (value) =>
                                setState(() => _healthConditions[key] = value),
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                      Text(
                        'Selected: $_selectedConditionsLabel',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _saving ? null : _save,
                          child: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Save Profile'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String get _selectedConditionsLabel {
    final selected = _healthConditions.entries
        .where((entry) => entry.value)
        .map((entry) => _healthConditionLabels[entry.key]!)
        .toList(growable: false);
    if (selected.isEmpty) {
      return 'None';
    }
    return selected.join(', ');
  }
}

class _ConditionTile extends StatelessWidget {
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ConditionTile({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: AppTheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}
