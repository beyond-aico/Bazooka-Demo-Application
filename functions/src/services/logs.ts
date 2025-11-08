import { db } from '../firebase';

export async function logAssistantIO(params: {
  userId: string; message: string; requestBody?: any; responseBody?: any; error?: any;
}) {
  try {
    const { userId, message, requestBody, responseBody, error } = params;
    await db.collection('assistant_logs').add({
      userId,
      message,
      requestBody: requestBody ?? null,
      responseBody: responseBody ?? null,
      error: error ? String(error?.message ?? error) : null,
      createdAt: new Date(),
    });
  } catch (e) {
    console.error('[assistant_logs] write failed:', e);
  }
}
