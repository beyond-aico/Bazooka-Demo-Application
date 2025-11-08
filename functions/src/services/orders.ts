import { db } from '../firebase';

export async function createOrder(payload: any) {
  const ref = await db.collection('orders').add({
    ...payload,
    status: 'PLACED',
    createdAt: new Date(),
  });
  return { ok: true, orderId: ref.id };
}
