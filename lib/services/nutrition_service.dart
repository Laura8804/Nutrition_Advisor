import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/daily_calories_result.dart';
import '../models/meal_entry.dart';
import '../models/nutrition_analysis_result.dart';
import '../models/user_profile.dart';
import 'calorie_engine.dart';
import 'food_lookup_service.dart';
import 'meal_parser.dart';
import 'portion_converter.dart';

class DatabaseStatus {
  final bool reachable;
  final bool setupRequired;
  final String message;

  const DatabaseStatus({
    required this.reachable,
    required this.setupRequired,
    required this.message,
  });
}

class NutritionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final MealParser _parser = MealParser();
  final FoodLookupService _lookupService = FoodLookupService();
  final PortionConverter _portionConverter = PortionConverter();
  final CalorieEngine _calorieEngine = CalorieEngine();

  MealParser get parser => _parser;

  String dateKeyFor(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<NutritionAnalysisResult> analyzeMeal(
    String text,
    String userId,
  ) async {
    final parsedFoods = await _parser.parseMealText(text);
    if (parsedFoods.isEmpty) {
      throw Exception('No foods could be parsed from the message.');
    }

    final profile = await _getUserProfile(userId);
    if (profile == null) {
      throw Exception('User profile not found.');
    }

    final now = DateTime.now();
    final dateKey = dateKeyFor(now);
    final analyzedFoods = <NutritionAnalysisFood>[];
    final entries = <MealEntry>[];

    for (final parsedFood in parsedFoods) {
      final lookup = await _lookupService.findFood(parsedFood.food);
      if (lookup == null) {
        continue;
      }

      final grams = _portionConverter.convertToGrams(
        parsedFood.food,
        parsedFood.quantity,
        parsedFood.unit,
      );
      final calories = _calorieEngine.calculateCalories(
        grams,
        lookup.caloriesPer100g,
      );

      analyzedFoods.add(
        NutritionAnalysisFood(
          name: parsedFood.food,
          grams: grams,
          calories: calories,
          quantity: parsedFood.quantity,
          unit: parsedFood.unit,
          source: lookup.source,
        ),
      );

      entries.add(
        MealEntry(
          food: parsedFood.food,
          grams: grams,
          calories: calories,
          timestamp: now,
          quantity: parsedFood.quantity,
          unit: parsedFood.unit,
          source: lookup.source,
        ),
      );
    }

    if (entries.isEmpty) {
      throw Exception(
        'Nutrition data could not be found for the foods in that message.',
      );
    }

    await _storeDailyEntries(userId, dateKey, entries);

    final dailyCalories = await getDailyCalories(userId, dateKey);
    final recommended = getRecommendedCalories(profile);
    final comparison = compareCalories(
      dailyCalories.totalCalories,
      recommended,
    );

    return NutritionAnalysisResult(
      foods: analyzedFoods,
      totalCalories: dailyCalories.totalCalories,
      recommendedCalories: recommended,
      status: comparison['status']! as String,
      difference: comparison['difference']! as double,
      dateKey: dateKey,
    );
  }

  Future<void> _storeDailyEntries(
    String userId,
    String dateKey,
    List<MealEntry> newEntries,
  ) async {
    final docRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('meals')
        .doc(dateKey);

    final existing = await docRef.get();
    final existingEntries = existing.exists
        ? List<Map<String, dynamic>>.from(
            existing.data()?['entries'] as List<dynamic>? ?? const [],
          )
        : <Map<String, dynamic>>[];

    final combinedEntries = [
      ...existingEntries,
      ...newEntries.map((entry) => entry.toMap()),
    ];

    final totalCalories = combinedEntries.fold<double>(
      0,
      (runningTotal, entry) =>
          runningTotal + ((entry['calories'] as num?)?.toDouble() ?? 0),
    );

    await docRef.set({
      'date': dateKey,
      'entries': combinedEntries,
      'totalCalories': double.parse(totalCalories.toStringAsFixed(2)),
      'updatedAt': Timestamp.now(),
    }, SetOptions(merge: true));
  }

  Future<DailyCaloriesResult> getDailyCalories(
    String userId,
    String date,
  ) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('meals')
          .doc(date)
          .get();

      if (!doc.exists) {
        return const DailyCaloriesResult(totalCalories: 0, foods: []);
      }

      final data = doc.data() ?? const {};
      final entries = (data['entries'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MealEntry.fromMap)
          .toList(growable: false);

      final totalCalories = entries.fold<double>(
        0,
        (runningTotal, entry) => runningTotal + entry.calories,
      );

      return DailyCaloriesResult(
        totalCalories: double.parse(totalCalories.toStringAsFixed(2)),
        foods: entries,
      );
    } catch (_) {
      return const DailyCaloriesResult(totalCalories: 0, foods: []);
    }
  }

  Future<double> getTodayCalories(String uid) async {
    final result = await getDailyCalories(uid, dateKeyFor(DateTime.now()));
    return result.totalCalories;
  }

  Stream<List<MealEntry>> mealHistoryStream(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('meals')
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
          final entries = <MealEntry>[];
          for (final doc in snapshot.docs) {
            final data = doc.data();
            final docEntries = (data['entries'] as List<dynamic>? ?? const [])
                .whereType<Map<String, dynamic>>()
                .map(MealEntry.fromMap);
            entries.addAll(docEntries);
          }

          entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return entries;
        });
  }

  double getRecommendedCalories(UserProfile userProfile) {
    final gender = userProfile.gender.toLowerCase().trim();
    return gender == 'male' ? 2500 : 2000;
  }

  Map<String, Object> compareCalories(double total, double recommended) {
    final lowerBound = recommended * 0.9;
    final upperBound = recommended * 1.1;
    final difference = double.parse((total - recommended).toStringAsFixed(2));

    if (total < lowerBound) {
      return {'status': 'under', 'difference': difference};
    }

    if (total > upperBound) {
      return {'status': 'over', 'difference': difference};
    }

    return {'status': 'optimal', 'difference': difference};
  }

  Future<DatabaseStatus> checkDatabaseStatus() async {
    try {
      await _firestore.collection('users').limit(1).get();
      return const DatabaseStatus(
        reachable: true,
        setupRequired: false,
        message: 'Firebase and Firestore are reachable.',
      );
    } on FirebaseException catch (error) {
      final needsSetup =
          error.code == 'permission-denied' ||
          error.code == 'failed-precondition' ||
          error.code == 'not-found';
      final message = switch (error.code) {
        'permission-denied' =>
          'Firestore responded, but access is blocked by rules. Update the database rules for signed-in users.',
        'failed-precondition' =>
          'Firestore responded, but an index or database setup step is still missing.',
        'not-found' =>
          'Firebase project is configured, but the Firestore database does not appear to be created yet.',
        _ =>
          'Firebase is configured, but Firestore check failed: ${error.message ?? error.code}.',
      };

      return DatabaseStatus(
        reachable: false,
        setupRequired: needsSetup,
        message: message,
      );
    } catch (error) {
      return DatabaseStatus(
        reachable: false,
        setupRequired: false,
        message: 'Could not reach Firestore: $error',
      );
    }
  }

  Future<void> clearMealHistory(String uid) async {
    final mealsRef =
        _firestore.collection('users').doc(uid).collection('meals');
    final snapshot = await mealsRef.get();

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  Future<UserProfile?> _getUserProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return UserProfile.fromMap(doc.data()!);
  }

  Future<void> seedFoodsToFirestoreIfEmpty() async {
    return;
  }
}
