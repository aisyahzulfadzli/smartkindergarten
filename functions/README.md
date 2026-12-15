Cloud Function: analyzeSkinOnUpload

Overview
- Trigger: Firebase Storage onFinalize (file uploaded)
- Downloads the image, sends it to an AI provider (OpenAI in this sketch),
  parses a short label + confidence, and saves a Firestore document in `skin_scans`.

Setup & deploy (quick)
1. Install dependencies in the functions folder:

```bash
cd app/functions
npm install
```

2. Set the OpenAI API key securely (recommended) using Firebase runtime config:

```bash
firebase functions:config:set openai.key="sk_..."
```

You can read the value inside the function via `functions.config().openai.key`.

Alternative (Secret Manager):
- Use `gcloud secrets` or `firebase functions:secrets:set` to store secrets and reference them in the function `secrets:` runtime config.

3. Deploy the function:

```bash
cd app
firebase deploy --only functions
```

4. Testing the flow
- The client app should upload images to `skin_scans/<...>` in Storage and create a Firestore document with `storagePath`.
- The function listens for Storage `onFinalize` events and will update the matching Firestore document with `label`, `confidence`, and `status: 'done'`.

Notes & production recommendations
- Large images encoded as inline base64 in prompts may hit request size limits. For robust production use either:
  - Generate a signed, short-lived Storage URL and pass that to a model that accepts image URLs.
  - Use Vertex AI (Gemini) which integrates directly with GCS/Cloud Storage.
- Prefer Secret Manager or `functions:secrets:set` instead of plain `functions:config:set` for high security.
- Add idempotency checks (match by `storagePath`), retries, and rate limiting.

