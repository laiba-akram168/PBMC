import 'dart:convert';
import 'package:http/http.dart' as http;

class GeminiService {
  final String _apiKey = 'YOUR_GEMINI_API_KEY'; // Replace with actual API key
  final String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent';

  GeminiService();

  /// Creates a PBMC-specific prompt with context about postpartum care
  String createPBMCPrompt(String userMessage) {
    return '''
You are a caring and knowledgeable PBMC (Postpartum Birth and Mental Care) AI assistant. 
You specialize in:
- Postpartum recovery and mental health
- Baby care and breastfeeding support
- Nutrition and wellness for new mothers
- Connecting mothers with therapy services
- Caretaker and marketplace services
- Emergency support when needed

Context: You are helping a new mother with postpartum care. Always be empathetic, supportive, and professional.

Important: If the user mentions any emergency situations, suicidal thoughts, or severe mental health crisis, immediately advise them to contact emergency services or their healthcare provider.

User's question: $userMessage

Please provide a helpful, empathetic response focused on postpartum care and support.
''';
  }

  /// Generates content using the Gemini API
  Future<String> generateContent(String prompt) async {
    try {
      // If no API key is configured, return a helpful fallback response
      if (_apiKey == 'AIzaSyAIXQ280HEPNAMK_M2b2h97G_uAQJzG8T0') {
        return _getFallbackResponse(prompt);
      }

      final response = await http.post(
        Uri.parse('$_baseUrl?key=$_apiKey'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.7,
            'topK': 40,
            'topP': 0.95,
            'maxOutputTokens': 1024,
          }
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final candidates = data['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final content = candidates[0]['content'];
          final parts = content['parts'] as List?;
          if (parts != null && parts.isNotEmpty) {
            return parts[0]['text'] ?? 'No response generated';
          }
        }
        return 'No response generated';
      } else {
        throw Exception('API Error: ${response.statusCode} - ${response.reasonPhrase}');
      }
    } catch (e) {
      return _getFallbackResponse(prompt);
    }
  }

  /// Provides fallback responses when API is not available
  String _getFallbackResponse(String prompt) {
    final lowerPrompt = prompt.toLowerCase();
    
    if (lowerPrompt.contains('emergency') || lowerPrompt.contains('crisis') || lowerPrompt.contains('suicidal')) {
      return '''🚨 **Emergency Support**

If you're having thoughts of self-harm or are in crisis, please:
• Call emergency services: 911 (US) or your local emergency number
• Contact your healthcare provider immediately  
• Call a crisis helpline for immediate support

You are not alone. Help is available 24/7.''';
    }
    
    if (lowerPrompt.contains('depression') || lowerPrompt.contains('anxiety') || lowerPrompt.contains('sad')) {
      return '''💜 **Postpartum Mental Health Support**

What you're feeling is valid and common. Postpartum depression and anxiety affect many new mothers.

**Helpful steps:**
• Reach out to your healthcare provider
• Consider talking to a therapist who specializes in perinatal mental health
• Join support groups for new mothers
• Practice self-care when possible
• Ask family and friends for support

Remember: This is temporary, and with proper support, you can feel better.''';
    }
    
    if (lowerPrompt.contains('sleep') || lowerPrompt.contains('tired') || lowerPrompt.contains('exhausted')) {
      return '''😴 **Sleep & Rest Support**

Sleep deprivation is one of the biggest challenges for new mothers.

**Tips for better rest:**
• Sleep when baby sleeps, even if it's just 20 minutes
• Accept help from others for household tasks
• Take turns with night feedings if possible
• Create a calming bedtime routine
• Consider safe co-sleeping practices if that works for your family

Your rest is important for both you and your baby.''';
    }
    
    if (lowerPrompt.contains('breastfeed') || lowerPrompt.contains('nursing') || lowerPrompt.contains('feeding')) {
      return '''🤱 **Breastfeeding Support**

Breastfeeding can be challenging, and every mother's journey is different.

**Common concerns and tips:**
• Latching issues: Consult a lactation consultant
• Low supply: Stay hydrated, eat well, and feed frequently
• Sore nipples: Check latch and consider nipple creams
• Engorgement: Use cold compresses and gentle massage

Remember: Fed is best, whether breast milk, formula, or combination.''';
    }
    
    if (lowerPrompt.contains('nutrition') || lowerPrompt.contains('diet') || lowerPrompt.contains('eating')) {
      return '''🥗 **Postpartum Nutrition**

Good nutrition supports your recovery and energy levels.

**Key nutrients:**
• Iron-rich foods for energy
• Protein for healing and strength
• Healthy fats for brain health
• Plenty of water for hydration
• Calcium for bone health

**Easy meal ideas:**
• Nutrient-dense smoothies
• One-pot meals you can prepare ahead
• Healthy snacks you can eat one-handed

Don't forget: Your body did amazing work - nourish it well!''';
    }
    
    return '''💜 **PBMC Support**

Thank you for reaching out! I'm here to support you through your postpartum journey.

I can help with:
• Mental health and emotional support
• Baby care and feeding questions  
• Recovery and self-care tips
• Connecting you with professional services
• Nutrition and wellness guidance

What specific area would you like to talk about today? Remember, you're doing an amazing job as a mother! 💪✨''';
  }
}