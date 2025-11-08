import { db } from '../firebase';

const CART_ID = 'current'; // In a real app, this would be dynamic per user.

export async function getCart() {
  const doc = await db.collection('carts').doc(CART_ID).get();
  return doc.exists ? (doc.data()?.items ?? []) : [];
}

export async function addCartItems(userId: string, itemsToAdd: Array<{ item: any; quantity: number }>) {
  if (!itemsToAdd || itemsToAdd.length === 0) return; // Do nothing if the list is empty

  const cartRef = db.collection('carts').doc(CART_ID);
  await db.runTransaction(async tx => {
    const snap = await tx.get(cartRef);
    const items: Array<{ item: any; quantity: number }> = snap.exists ? ((snap.data()?.items ?? []) as any[]) : [];

    for (const { item, quantity } of itemsToAdd) {
        if (!item || !item.id || !quantity) continue; // Skip invalid entries

        const idx = items.findIndex(it => it?.item?.id === item.id);
        if (idx >= 0) {
            items[idx] = { ...items[idx], quantity: Number(items[idx].quantity ?? 0) + quantity };
        } else {
            items.push({ item, quantity });
        }
    }
    tx.set(cartRef, { items, timestamp: new Date() }, { merge: true });
  });
}


export async function addCartItem(userId: string, item: any, quantity: number) {
  await addCartItems(userId, [{ item, quantity }]);
}

export async function removeCartItem(userId: string, itemId: string, quantityToRemove: number) {
  const cartRef = db.collection('carts').doc(CART_ID);
  await db.runTransaction(async tx => {
    const snap = await tx.get(cartRef);
    if (!snap.exists) return;

    let items: Array<{ item: any; quantity: number }> = (snap.data()?.items ?? []) as any[];
    const idx = items.findIndex(it => it?.item?.id === itemId);

    if (idx >= 0) {
      const currentQuantity = items[idx].quantity;
      if (currentQuantity <= quantityToRemove) {
        items.splice(idx, 1); // Remove item completely
      } else {
        items[idx].quantity -= quantityToRemove; // Decrease quantity
      }
      tx.update(cartRef, { items });
    }
  });
}

export async function clearCart(userId: string) {
  const cartRef = db.collection('carts').doc(CART_ID);
  await cartRef.set({ items: [], timestamp: new Date() });
}