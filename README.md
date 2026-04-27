# Nutrition Advisor

Flutter nutrition analysis app with Firebase Authentication, Cloud Firestore storage, and frontend API calls to Groq, Open Food Facts, and USDA FoodData Central.

## Current architecture

- frontend: Flutter
- storage: Firebase Firestore
- AI meal parsing and chat reasoning: Groq API from the frontend
- food lookup: Open Food Facts first, USDA fallback
- calorie tracking: stored per day in Firestore

API logic stays in the frontend for this project.

## Frontend environment variables

This app reads API keys from Flutter compile-time environment values:

- `REACT_APP_GROQ_KEY`
- `REACT_APP_USDA_KEY`

Even though those names are React-style, they are supported here through `String.fromEnvironment(...)` in [api_config.dart](C:/Users/USER/Desktop/Laura_Sheebah/Nutrition%20Advisor/nutrition_advisor/lib/services/api_config.dart).

Run the app like this:

```bash
flutter run --dart-define=REACT_APP_GROQ_KEY=your_groq_key --dart-define=REACT_APP_USDA_KEY=your_usda_key
```

Open Food Facts does not require an API key.

## Firebase status

This repository is already connected to the Firebase project `nutrition-advisor-329aa`.

Verified locally on April 9, 2026:

- Firebase CLI is installed.
- Firebase CLI is logged in.
- `.firebaserc` points to `nutrition-advisor-329aa`.
- `lib/firebase_options.dart` exists.
- `android/app/google-services.json` exists.
- The default Firestore database exists at `projects/nutrition-advisor-329aa/databases/(default)`.

## Firestore data structure

The app now stores daily intake in:

- `users/{uid}` for profile data
- `users/{uid}/meals/{date}` for daily meal documents

Each daily meal document contains:

```json
{
  "date": "2026-04-09",
  "entries": [
    {
      "food": "chapati",
      "grams": 200,
      "calories": 600,
      "timestamp": "Firestore Timestamp",
      "quantity": 2,
      "unit": "pieces",
      "source": "USDA"
    }
  ],
  "totalCalories": 1800
}
```

## Analysis flow

The main pipeline is implemented in [nutrition_service.dart](C:/Users/USER/Desktop/Laura_Sheebah/Nutrition%20Advisor/nutrition_advisor/lib/services/nutrition_service.dart):

1. parse meal text with Groq
2. fallback to local parsing if Groq JSON is invalid
3. look up calories in Open Food Facts
4. fallback to USDA if needed
5. convert portions to grams
6. calculate calories
7. store entries in Firestore
8. compute daily total
9. compare daily total with recommended calories

## Core files

- [api_config.dart](C:/Users/USER/Desktop/Laura_Sheebah/Nutrition%20Advisor/nutrition_advisor/lib/services/api_config.dart)
- [meal_parser.dart](C:/Users/USER/Desktop/Laura_Sheebah/Nutrition%20Advisor/nutrition_advisor/lib/services/meal_parser.dart)
- [food_lookup_service.dart](C:/Users/USER/Desktop/Laura_Sheebah/Nutrition%20Advisor/nutrition_advisor/lib/services/food_lookup_service.dart)
- [portion_converter.dart](C:/Users/USER/Desktop/Laura_Sheebah/Nutrition%20Advisor/nutrition_advisor/lib/services/portion_converter.dart)
- [calorie_engine.dart](C:/Users/USER/Desktop/Laura_Sheebah/Nutrition%20Advisor/nutrition_advisor/lib/services/calorie_engine.dart)
- [nutrition_service.dart](C:/Users/USER/Desktop/Laura_Sheebah/Nutrition%20Advisor/nutrition_advisor/lib/services/nutrition_service.dart)
- [chat_service.dart](C:/Users/USER/Desktop/Laura_Sheebah/Nutrition%20Advisor/nutrition_advisor/lib/services/chat_service.dart)
- [groq_service.dart](C:/Users/USER/Desktop/Laura_Sheebah/Nutrition%20Advisor/nutrition_advisor/lib/services/groq_service.dart)

## Firestore rules

Deploy rules with:

```bash
firebase deploy --only firestore:rules --project nutrition-advisor-329aa
```

Current rules allow each signed-in user to read and write:

- their own profile
- their own daily meals under `users/{uid}/meals/{date}`

## Verification

Local verification completed:

```bash
flutter analyze lib
```

Result: no issues found.
