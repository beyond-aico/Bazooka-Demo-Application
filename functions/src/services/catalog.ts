import { db } from '../firebase';

export async function listCategories(): Promise<string[]> {
  const snap = await db.collection('items').get();
  const set = new Set<string>();
  snap.forEach(d => set.add(((d.data().category as string) ?? 'Unknown').trim()));
  return Array.from(set);
}

export async function findItemByIdOrTitle(key: string) {
  const items = db.collection('items');

  const byId = await items.doc(key).get();
  if (byId.exists) return { id: byId.id, ...(byId.data() as any) };

  const q = await items.where('title', '==', key).limit(1).get();
  if (!q.empty) {
    const doc = q.docs[0];
    return { id: doc.id, ...(doc.data() as any) };
  }
  return null;
}
