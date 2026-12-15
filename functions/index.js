const functions = require('firebase-functions');
const admin = require('firebase-admin');
const fetch = require('node-fetch');

admin.initializeApp();

// Configure: set OPENAI_API_KEY in environment before deploying
// This function triggers when a file is uploaded to Storage.
exports.analyzeSkinOnUpload = functions.storage.object().onFinalize(async (object) => {
  try {
    const bucket = admin.storage().bucket(object.bucket);
    const filePath = object.name;
    if (!filePath) return null;

    // Only process uploads under skin_scans/
    if (!filePath.startsWith('skin_scans/')) return null;

    const file = bucket.file(filePath);
    const [buffer] = await file.download();

    // Prefer functions config (secure) and fall back to env var for local testing
    const apiKey = (functions.config && functions.config().openai && functions.config().openai.key) || process.env.OPENAI_API_KEY;
    if (!apiKey) {
      console.error('OpenAI API key not set. Set via `firebase functions:config:set openai.key="..."` or env var OPENAI_API_KEY');
      return null;
    }

    // Prepare a simple request to OpenAI (Responses/Chat style).
    // NOTE: adapt the request to the exact API you want (Vertex AI / Gemini or OpenAI Responses).
    // Note: sending large base64 payloads to the OpenAI Chat API may hit size limits.
    // This prototype sends the image as base64 inline; for large images, consider
    // using a signed Storage URL or Vertex AI (Gemini).
    const base64 = buffer.toString('base64');
    const prompt = `Identify the most likely skin condition shown in the image. Reply with a one-line label and a confidence percentage. Image (base64): ${base64}`;

    let resp, json;
    try {
      resp = await fetch('https://api.openai.com/v1/chat/completions', {
        method: 'POST',
        headers: {
          'Authorization': `Bearer ${apiKey}`,
          'Content-Type': 'application/json'
        },
        body: JSON.stringify({
          model: 'gpt-4o-mini',
          messages: [
            { role: 'system', content: 'You are a concise medical image classifier. Output a short label and a confidence percentage.' },
            { role: 'user', content: prompt }
          ],
          max_tokens: 200
        })
      });
      json = await resp.json();
    } catch (callErr) {
      console.error('OpenAI call failed', callErr);
      throw callErr;
    }
    let label = null;
    let confidence = null;

    // Basic parsing: try to read assistant first message
    try {
      const assistant = json.choices && json.choices[0] && json.choices[0].message && json.choices[0].message.content;
      if (assistant) {
        // naive parse: look for first line as label, look for a percent number
        const text = assistant.trim();
        label = text.split('\n')[0];
        const m = text.match(/(\d{1,3})\s*%/);
        if (m) confidence = Number(m[1]);
      }
    } catch (e){
      console.warn('Failed parsing AI response', e);
    }

    // Fallbacks
    if (!label) label = 'unknown';
    if (!confidence) confidence = 0;

    const col = admin.firestore().collection('skin_scans');
    // Try to find an existing document that the client created before upload
    const querySnap = await col.where('storagePath', '==', filePath).limit(1).get();
    if (!querySnap.empty) {
      const docRef = querySnap.docs[0].ref;
      await docRef.update({
        label,
        confidence,
        analyzedAt: admin.firestore.FieldValue.serverTimestamp(),
        status: 'done',
        analysisSource: 'openai'
      });
      console.log('Updated existing analysis document for', filePath);
    } else {
      const doc = {
        imageUrl: `gs://${object.bucket}/${filePath}`,
        storagePath: filePath,
        label,
        confidence,
        status: 'done',
        analysisSource: 'openai',
        analyzedAt: admin.firestore.FieldValue.serverTimestamp()
      };
      await col.add(doc);
      console.log('Created new analysis document for', filePath);
    }
    return null;
  } catch (err) {
    console.error('analyzeSkinOnUpload error', err);
    return null;
  }
});
