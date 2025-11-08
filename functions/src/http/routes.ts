import { Router } from 'express';
import * as admin from 'firebase-admin';
import { callAssistantDrive } from '../assistant/gateway';
import { executeAction } from '../assistant/execute';
import { logAssistantIO } from '../services/logs';
import type { DriveRequestBody } from '../types';

const db = admin.firestore();
const router = Router();

// --- Health
router.get('/health', (_req, res) => res.status(200).json({ ok: true, service: 'bazooka-backend' }));

// --- Menu (UPDATED: ordered results)
router.get('/menu', async (req, res) => {
  try {
    const qCat = (req.query.category as string | undefined)?.trim();
    let q: FirebaseFirestore.Query = db.collection('items');
    if (qCat && qCat !== 'All Products') {
      q = q.where('category', '==', qCat);
    }

    // Ensure deterministic ordering (and satisfy Firestore composite index rules if needed)
    q = q.orderBy('category').orderBy('title');

    const snap = await q.get();
    res.json({ items: snap.docs.map(d => ({ id: d.id, ...d.data() })) });
  } catch (e: any) {
    res.status(500).json({ error: e.message });
  }
});

// --- Categories (UPDATED: sorted alphabetically)
router.get('/categories', async (_req, res) => {
  try {
    const snap = await db.collection('items').get();
    const set = new Set<string>();
    snap.forEach(d => set.add(((d.data().category as string) ?? 'Unknown').trim()));

    const sorted = Array.from(set).sort((a, b) => a.localeCompare(b));

    res.json({ categories: sorted });
  } catch (e: any) {
    res.status(500).json({ error: e.message });
  }
});

// --- Cart (read/write similar to your current endpoints)
router.get('/cart', async (_req, res) => {
  try {
    const doc = await db.collection('carts').doc('current').get();
    const items = doc.exists ? (doc.data()?.items ?? []) : [];
    res.json({ items });
  } catch (e: any) {
    res.status(500).json({ error: e.message });
  }
});

router.post('/cart', async (req, res) => {
  try {
    const items = (req.body?.items ?? []) as any[];
    await db.collection('carts').doc('current').set({ items, timestamp: new Date() });
    res.json({ ok: true, count: items.length });
  } catch (e: any) {
    res.status(500).json({ error: String(e?.message ?? e) });
  }
});

// --- Orders (unchanged from your existing index.ts)
router.post('/orders', async (req, res) => {
  try {
    const ref = await db.collection('orders').add({ ...req.body, status: 'PLACED', createdAt: new Date() });
    res.json({ ok: true, orderId: ref.id });
  } catch (e: any) {
    res.status(500).json({ error: String(e?.message ?? e) });
  }
});

router.get('/orders', async (req, res) => {
  try {
    const limitReq = Number(req.query.limit ?? 20);
    const order = (String(req.query.order ?? 'desc').toLowerCase() === 'asc') ? 'asc' : 'desc';
    let q: FirebaseFirestore.Query = db.collection('orders');
    q = q.orderBy('createdAt', order as any).limit(Math.min(Math.max(limitReq, 1), 100));
    const snap = await q.get();
    res.json({ orders: snap.docs.map(d => ({ id: d.id, ...d.data() })) });
  } catch (e: any) {
    res.status(500).json({ error: String(e?.message ?? e) });
  }
});

// ============= ASSISTANT DRIVER =============
router.post('/assistant/drive', async (req, res) => {
  const userId = (req.body as any)?.user?.id ?? 'dev-user';
  const message = (req.body as any)?.message ?? '';

  try {
    if (!message) return res.status(400).json({ ok: false, error: 'message_required' });

    // 1. Call Assistant API (via our secure gateway)
    const decision = await callAssistantDrive(message, userId);
    
    // Log the interaction
    await logAssistantIO({ userId, message, responseBody: decision });

    // 2. Execute the action against our database (e.g., update cart)
    // Guard for the case where the assistant returned no action.
    const executionResult = decision.action
      ? await executeAction(userId, decision.action)
      : { effects: {} as Record<string, any> };

    // 3. Merge effects: The assistant provides UI effects (nav, highlight),
    //    and the executor provides data effects (cart updated). We combine them.
    const finalEffects = { ...decision.effects, ...executionResult.effects };

    // 4. Return the final unified response to the Flutter App
    return res.json({
      ok: true,
      reply: decision.reply,
      action: decision.action, // Pass the action for debugging/visibility on the client
      effects: finalEffects,   // The combined effects for the UI to render
      trace: decision.trace,
    });
    
  } catch (e: any) {
    await logAssistantIO({ userId, message, error: e });
    console.error('[ASSISTANT DRIVE ERROR]', e);
    return res.status(500).json({ ok: false, error: e.message || 'Assistant drive failed' });
  }
});

export default router;