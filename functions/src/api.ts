// /
// import express from 'express';
// import { callAssistant } from './assistantClient';

// // TODO: Replace these with your real implementations
// async function getCategories(): Promise<string[]> {
//   // Example: return from your menu store; keep it small
//   return ['Offers', 'Meals', 'Chicken Sandwich', 'Beef Sandwich', 'Desserts', 'Soft Drinks'];
// }
// async function getItemsSample(limit = 12): Promise<Array<{id: string; title?: string; title_ar?: string; category?: string; aliases?: string[]}>> {
//   // Example: top items; include Arabic titles/aliases when you have them
//   return [
//     { id: '4', title: 'Sprite', category: 'Soft Drinks', title_ar: 'سبرايت', aliases: ['سبرايت', 'sprite'] },
//     { id: '2', title: 'Classic Super Bazooka', category: 'Chicken Sandwich', title_ar: 'كلاسيك سوبر بازوكا' },
//   ].slice(0, limit);
// }
// // This should call your existing cart write path
// async function addCartItem(userId: string, itemId: string, quantity: number) {
//   // TODO: wire to your existing `/cart` logic or Firestore service.
//   // For emulator bring-up, we just simulate:
//   console.log('[DEV] addCartItem', { userId, itemId, quantity });
// }

// const router = express.Router();

// /**
//  * POST /assistant/drive
//  * Dev-only: sends a message to Assistant API, executes the returned action via your backend, and returns the effects.
//  */
// router.post('/assistant/drive', async (req, res) => {
//  try {
//     const { message, user } = req.body ?? {};
//     const assistantRes = await callAssistant( message, user );

//     const reply = assistantRes?.reply ?? '';
//     const action = assistantRes?.action ?? null;

//     const effects: any = {};

//     switch (action?.type) {
//       case 'ADD_TO_CART':
//         effects.addToCart = {
//           itemId: action.payload?.item,
//           name: action.payload?.name,
//           quantity: Number(action.payload?.quantity ?? 1)
//         };
//         break;

//       case 'NAVIGATE_CATEGORY':
//         effects.navigate = { category: action.payload?.category };
//         break;

//       case 'CHECKOUT':
//         effects.checkout = { go: true };
//         break;

//       default:
//         // no-op
//         break;
//     }

//     return res.json({ ok: true, reply, effects });
//   } catch (e: any) {
//     return res.status(500).json({ ok: false, error: e?.message ?? 'assistant_failed' });
//   }
// });

// export default router;

