require('dotenv').config({ path: '.env' });

const { onRequest } = require('firebase-functions/v2/https');
const logger = require('firebase-functions/logger');

exports.groqNutritionAdvice = onRequest({ cors: true }, async (req, res) => {
  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'Method not allowed' });
  }

  try {
    const apiKey = process.env.GROQ_API_KEY;

    if (!apiKey) {
      return res.status(500).json({
        error: 'Groq API key not configured. Set GROQ_API_KEY in the function environment before deploying.',
      });
    }

    const {
      prompt,
      meal,
      calories,
      bmiStatus,
      healthConditions = [],
      ruleRecommendations = [],
    } = req.body || {};

    const finalPrompt = [
      prompt ||
        'You are a nutrition assistant for Ugandan users. Give practical, culturally relevant advice. Do not provide medical diagnosis.',
      `Meal: ${meal ?? 'unknown'}`,
      `Calories: ${calories ?? 0}`,
      `BMI status: ${bmiStatus ?? 'unknown'}`,
      `Health conditions: ${
        Array.isArray(healthConditions) && healthConditions.length > 0
          ? healthConditions.join(', ')
          : 'none'
      }`,
      `Rule recommendations: ${
        Array.isArray(ruleRecommendations) && ruleRecommendations.length > 0
          ? ruleRecommendations.join(' | ')
          : 'none'
      }`,
    ].join('\n');

    const groqResponse = await fetch(
      'https://api.groq.com/openai/v1/chat/completions',
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${apiKey}`,
        },
        body: JSON.stringify({
          model: process.env.GROQ_MODEL || 'llama-3.3-70b-versatile',
          messages: [
            {
              role: 'system',
              content:
                'You are a nutrition assistant for Ugandan users. Give practical, culturally relevant advice. Do not provide medical diagnosis.',
            },
            {
              role: 'user',
              content: finalPrompt,
            },
          ],
          temperature: 0.5,
          max_completion_tokens: 350,
        }),
      }
    );

    const json = await groqResponse.json();

    if (!groqResponse.ok) {
      logger.error('Groq API error:', json);
      return res.status(groqResponse.status).json({
        error: 'Groq API request failed',
        details: json,
      });
    }

    const text =
      json?.choices?.[0]?.message?.content ||
      'I could not generate advice right now. Please follow the rule-based guidance.';

    return res.status(200).json({
      message: text,
    });
  } catch (error) {
    logger.error('groqNutritionAdvice failed:', error);
    return res.status(500).json({
      error: 'Internal server error',
    });
  }
});
