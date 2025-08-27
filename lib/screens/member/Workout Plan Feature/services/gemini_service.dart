import 'dart:convert';
import 'package:fitfusion/screens/member/Chat%20with%20your%20AI%20fitness%20Trainer/model/chat_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:fitfusion/models/onboard_userData.dart';
import 'package:fitfusion/models/diet_plan_model.dart' hide Meal;
import 'package:fitfusion/models/workout_plan.dart';
import 'package:fitfusion/models/gemini_meal_model.dart';
import 'package:fitfusion/models/diet_preferences_model.dart';

class GeminiService {
  static final String _apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
  static const String _model = 'gemini-2.0-flash';
  static const String _apiUrl =
      'https://generativelanguage.googleapis.com/v1/models/$_model:generateContent';

  Future<List<DailyPlan>> generateWorkoutPlan(
    OnBoardUserData preferences,
  ) async {
    if (_apiKey.isEmpty) {
      throw Exception('API key not found. Please check your .env file');
    }

    final prompt = '''
Generate a 1-week workout plan for a user with the following details:
- Weight: ${preferences.weight ?? 'N/A'} ${preferences.weightUnit}
- Height: ${preferences.height ?? 'N/A'} cm
- Age: ${preferences.age ?? 'N/A'}
- Gender: ${preferences.gender ?? 'N/A'}
- Goal: ${preferences.goal ?? 'N/A'}
- Experience Level: ${preferences.experienceLevel ?? 'N/A'}
- Specialty: ${preferences.specialty ?? 'N/A'}

Return the plan as a valid JSON object with the following structure:
{
  "plan": [
    {
      "day": "Day 1",
      "focus": "Cardio & Lower Body",
      "exercises": [
        {"name": "Treadmill Walk", "sets": 1, "reps": null, "duration": "30 mins"},
        {"name": "Squats", "sets": 3, "reps": "10", "duration": null}
      ],
      "warmUp": "5 mins light cardio",
      "coolDown": "5 mins stretching",
      "notes": "Focus on form"
    }
  ]
}
Ensure:
1. The response is ONLY valid JSON with no extra text, Markdown, or code fences.
2. Include all 7 days (Day 1 to Day 7) with unique "day" fields.
3. Each exercise has "name" (string), "sets" (integer), "reps" (string or null), and "duration" (string or null).
4. Include "warmUp", "coolDown", and "notes" (strings) for each day.
5. The JSON is properly formatted and complete.
6. Tailor the plan based on the user's weight, height, age, gender, goal, experience level, and specialty.
''';

    try {
      final response = await http.post(
        Uri.parse('$_apiUrl?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {'temperature': 0.7, 'maxOutputTokens': 2000},
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['candidates']?[0]['content']?['parts']?[0]['text'];
        if (text == null) {
          throw Exception('No content in response');
        }

        String cleanedText = text.trim();
        cleanedText = cleanedText.replaceAll(RegExp(r'^```json\s*'), '');
        cleanedText = cleanedText.replaceAll(RegExp(r'\s*```$'), '');
        cleanedText = cleanedText.trim();

        try {
          final jsonPlan = jsonDecode(cleanedText);
          final planList =
              (jsonPlan['plan'] as List)
                  .map(
                    (dayPlan) =>
                        DailyPlan.fromMap(dayPlan as Map<String, dynamic>),
                  )
                  .toList();

          if (planList.length != 7) {
            throw Exception('Expected 7 days but got ${planList.length}');
          }

          return planList;
        } catch (e) {
          if (cleanedText.endsWith('...') || !cleanedText.endsWith('}')) {
          }
          throw Exception('Failed to parse JSON: $e\nResponse: $cleanedText');
        }
      } else {
        throw Exception(
          'API request failed: ${response.statusCode}\n${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Error generating workout plan: $e');
    }
  }

  Future<List<DailyMeal>> generateDietPlan(OnBoardUserData preferences) async {
    if (_apiKey.isEmpty) {
      throw Exception('API key not found. Please check your .env file');
    }

    final prompt = '''
Generate a 1-week diet plan for a user with the following details:
- Weight: ${preferences.weight ?? 'N/A'} ${preferences.weightUnit}
- Height: ${preferences.height ?? 'N/A'} cm
- Age: ${preferences.age ?? 'N/A'}
- Gender: ${preferences.gender ?? 'N/A'}
- Goal: ${preferences.goal ?? 'N/A'}
- Experience Level: ${preferences.experienceLevel ?? 'N/A'}
- Specialty: ${preferences.specialty ?? 'N/A'}

Return the plan as a valid JSON object with the following structure:
{
  "plan": [
    {
      "day": "Day 1",
      "meals": [
        {
          "name": "Breakfast",
          "time": "8:00 AM",
          "calories": "300",
          "description": "Oatmeal with fruits"
        },
        {
          "name": "Lunch",
          "time": "1:00 PM",
          "calories": "500",
          "description": "Grilled chicken salad"
        },
        {
          "name": "Dinner",
          "time": "7:00 PM",
          "calories": "400",
          "description": "Salmon with veggies"
        }
      ],
      "notes": "Stay hydrated"
    }
  ]
}
Ensure:
1. The response is ONLY valid JSON with no extra text, Markdown, or code fences.
2. Include all 7 days (Day 1 to Day 7) with unique "day" fields.
3. Each day includes a "meals" array with at least 3 meal entries (Breakfast, Lunch, Dinner).
4. Each meal has "name" (string), "time" (string), "calories" (string), and "description" (string).
5. Include "notes" (string) for each day.
6. The JSON is properly formatted and complete.
7. Tailor the plan based on the user's weight, height, age, gender, goal, experience level, and specialty.
''';

    try {
      final response = await http.post(
        Uri.parse('$_apiUrl?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {'temperature': 0.7, 'maxOutputTokens': 2000},
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['candidates']?[0]['content']?['parts']?[0]['text'];
        if (text == null) {
          throw Exception('No content in response');
        }

        String cleanedText = text.trim();
        cleanedText = cleanedText.replaceAll(RegExp(r'^```json\s*'), '');
        cleanedText = cleanedText.replaceAll(RegExp(r'\s*```$'), '');
        cleanedText = cleanedText.trim();

        try {
          final jsonPlan = jsonDecode(cleanedText);
          final planList =
              (jsonPlan['plan'] as List)
                  .map(
                    (dayPlan) =>
                        DailyMeal.fromMap(dayPlan as Map<String, dynamic>),
                  )
                  .toList();

          if (planList.length != 7) {
            throw Exception('Expected 7 days but got ${planList.length}');
          }

          return planList;
        } catch (e) {
          if (cleanedText.endsWith('...') || !cleanedText.endsWith('}')) {
          }
          throw Exception('Failed to parse JSON: $e\nResponse: $cleanedText');
        }
      } else {
        throw Exception(
          'API request failed: ${response.statusCode}\n${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Error generating diet plan: $e');
    }
  }

  Future<ChatMessage> getFitnessTrainerResponse(
    String userMessage,
    String userId,
  ) async {
    if (_apiKey.isEmpty) {
      throw Exception('API key not found. Please check your .env file');
    }

    final prompt = '''
You are an AI fitness trainer for the Fit Fusion app. Your role is to provide helpful, accurate, and motivational fitness advice. Respond to the user's query in a friendly, professional, and concise manner. Focus on topics like workouts, diet, fitness goals, and motivation. Avoid medical advice beyond general health tips. Use the following user message as context:

User Message: "$userMessage"

Respond in plain text (no JSON, no Markdown, no code fences). Keep the response under 200 words.
''';

    try {
      final response = await http.post(
        Uri.parse('$_apiUrl?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {'temperature': 0.8, 'maxOutputTokens': 200},
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['candidates']?[0]['content']?['parts']?[0]['text'];
        if (text == null) {
          throw Exception('No content in response');
        }

        return ChatMessage(
          message: text.trim(),
          sender: 'AI Trainer',
          timestamp: DateTime.now(),
        );
      } else {
        throw Exception(
          'API request failed: ${response.statusCode}\n${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Error getting AI response: $e');
    }
  }

  

  Future<List<Meal>> generateDietPlanFromPreferences(DietPreferences preferences) async {
    final prompt = _buildDietPrompt(preferences);
    return _generateDietPlanWithPrompt(prompt);
  }

  // This is an enhanced prompt function that explicitly instructs the model 
// about JSON formatting to reduce errors
String _buildDietPrompt(DietPreferences preferences) {
  return '''
Generate a personalized diet plan for a user with these preferences:
- Diet Type: ${preferences.dietType ?? 'No specific diet'}
- Allergies: ${preferences.allergies.isEmpty ? 'None' : preferences.allergies.join(', ')}
- Disliked Foods: ${preferences.dislikedFoods.isEmpty ? 'None' : preferences.dislikedFoods.join(', ')}
- Preferred Foods: ${preferences.preferredFoods.isEmpty ? 'None' : preferences.preferredFoods.join(', ')}
- Meals Per Day: ${preferences.mealsPerDay}
- Include Snacks: ${preferences.includeSnacks ? 'Yes' : 'No'}
- Calorie Target: ${preferences.calorieTarget} calories
- Goal: ${preferences.goal ?? 'Maintenance'}
- Macro Focus: ${_formatMacroFocus(preferences.macroFocus)}

Return the plan as VALID JSON with this structure exactly as shown below:
{
  "meals": [
    {
      "name": "Meal name",
      "time": "HH:MM AM/PM",
      "foods": [
        {
          "name": "Food item",
          "quantity": "Amount",
          "calories": "Number",
          "protein": "Number",
          "carbs": "Number",
          "fat": "Number"
        }
      ],
      "totalCalories": "Sum of food calories",
      "totalProtein": "Sum of protein",
      "totalCarbs": "Sum of carbs", 
      "totalFat": "Sum of fat",
      "notes": "Optional notes"
    }
  ]
}

CRITICAL RULES:
1. Return ONLY valid, properly-formatted JSON - no extra text, markdown, or code fences
2. Do NOT format "meals" as a string! It must be a proper JSON array with square brackets
3. Include exactly ${preferences.mealsPerDay} meals
4. Each meal must have 2-5 food items
5. All numeric values must be strings (e.g., "250" not 250)
6. Total daily calories should be within 10% of target
7. Avoid allergens and disliked foods
8. Include preferred foods when possible
9. Double-check your JSON syntax before returning
''';
}

  String _formatMacroFocus(Map<String, bool> macroFocus) {
    return macroFocus.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .join(', ') ?? 'Balanced';
  }

  Future<List<Meal>> _generateDietPlanWithPrompt(String prompt) async {
  if (_apiKey.isEmpty) {
    debugPrint('API key not found in .env file');
    throw Exception('API key not found. Please check your .env file');
  }

  try {
    debugPrint('Sending request to Gemini API with prompt: $prompt');
    final response = await http.post(
      Uri.parse('$_apiUrl?key=$_apiKey'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [{'parts': [{'text': prompt}]}],
        'generationConfig': {
          'temperature': 0.7,
          'maxOutputTokens': 2000,
        },
      }),
    );

    debugPrint('API response status: ${response.statusCode}');
    
    if (response.statusCode != 200) {
      debugPrint('API request failed with status ${response.statusCode}');
      throw Exception('API request failed: ${response.statusCode}\n${response.body}');
    }

    final responseData = jsonDecode(response.body);
    final text = responseData['candidates']?[0]['content']?['parts']?[0]['text']?.toString() ?? '';

    if (text.isEmpty) {
      debugPrint('Empty response from API');
      throw Exception('Empty response from API');
    }

    debugPrint('Raw API response text: $text');

    final cleanedJson = _cleanAndValidateJson(text);
    debugPrint('Cleaned JSON: $cleanedJson');

    try {
      final jsonData = jsonDecode(cleanedJson);
      
      if (jsonData['meals'] == null) {
        debugPrint('Invalid response format - missing meals key');
        throw Exception('Invalid response format: missing meals key');
      }

      final meals = (jsonData['meals'] as List)
          .map((meal) => Meal.fromMap(meal as Map<String, dynamic>))
          .toList();

      debugPrint('Successfully parsed ${meals.length} meals');
      return meals;
    } catch (e) {
      debugPrint('Error parsing JSON: $e');
      debugPrint('Problematic JSON: $cleanedJson');
      throw Exception('Failed to parse JSON: $e\nJSON: $cleanedJson');
    }
  } catch (e, stackTrace) {
    debugPrint('Error in _generateDietPlanWithPrompt: $e');
    debugPrint('Stack trace: $stackTrace');
    throw Exception('Failed to generate diet plan: $e');
  }
}



  String _cleanAndValidateJson(String rawText) {
  try {
    debugPrint('Original raw text: $rawText');
    
    // Remove any markdown code fences
    String cleaned = rawText.replaceAll(RegExp(r'^```json|```$'), '').trim();
    debugPrint('After removing code fences: $cleaned');
    
    // Check if "meals" is a string containing an array instead of a proper JSON array
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'"meals"\s*:\s*"(\[.+?\])"|"meals"\s*:\s*"(\[.+)'), 
      (match) {
        // Get the content in quotes (the string that should be a JSON array)
        String arrayString = match.group(1) ?? match.group(2) ?? '';
        // Unescape any escaped quotes within the string
        arrayString = arrayString.replaceAll('\\"', '"');
        // Return the correct JSON format with meals as an actual array, not a string
        return '"meals": $arrayString';
      }
    );
    debugPrint('After fixing meals array: $cleaned');
    
    // Fix common JSON issues
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'"(\w+)":\s*([^"\s{[].+?[^"\s}\]]*)(?=[,}\]])'),
      (match) => '"${match.group(1)}": "${match.group(2)}"',
    );
    debugPrint('After fixing unquoted values: $cleaned');

    // Ensure all numbers are strings
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'"(\w+)":\s*(\d+(\.\d+)?)(?=[,}\]])'),
      (match) => '"${match.group(1)}": "${match.group(2)}"',
    );
    debugPrint('After converting numbers to strings: $cleaned');

    // Remove trailing commas
    cleaned = cleaned.replaceAll(RegExp(r',\s*([}\]])'), r'$1');
    debugPrint('After removing trailing commas: $cleaned');

    // Validate basic JSON structure
    if (!cleaned.startsWith('{') || !cleaned.endsWith('}')) {
      debugPrint('Invalid JSON structure - missing braces');
      throw Exception('Invalid JSON structure in API response');
    }

    // Try to parse to validate
    jsonDecode(cleaned);
    
    return cleaned;
  } catch (e) {
    debugPrint('Error cleaning JSON: $e');
    debugPrint('Problematic JSON content: $rawText');
    throw Exception('Failed to clean JSON: $e\nOriginal content: $rawText');
  }
}
}
