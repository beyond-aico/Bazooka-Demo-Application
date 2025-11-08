// src/assistant/execute.ts
import type { AssistantAction } from '../types';
import { findItemByIdOrTitle } from '../services/catalog';
import { addCartItem, removeCartItem, clearCart, addCartItems } from '../services/cart';
import { logger } from 'firebase-functions/v1';

export type ExecutionResult = {
  effects: any;
};

/**
 * Executes a validated AssistantAction against the database.
 * The primary job is to perform writes (add/remove from cart) and translate
 * actions into UI effects.
 */
export async function executeAction(userId: string, action: AssistantAction): Promise<ExecutionResult> {
  let effects: any = {};

  logger.info(`Executing action: ${action.type} for user ${userId}`, { action });

  switch (action.type) {
    case 'ADD_TO_CART': {
      const { itemId, quantity = 1 } = action.payload;
      const key = (itemId || '').toString().trim();
      if (key) {
        const item = await findItemByIdOrTitle(key);
        if (item) {
          await addCartItem(userId, item, quantity);
          // Tell the UI that the cart has changed and needs a refresh.
          effects.cart = { updated: true };
        } else {
          logger.warn(`Action failed: ADD_TO_CART could not find item '${key}'`);
        }
      }
      break;
    }
    
     case 'BATCH_ADD_TO_CART': {
      const { items } = action.payload;
      const itemsToAdd: Array<{ item: any; quantity: number }> = [];

      if (items && Array.isArray(items)) {
        // Use Promise.all to find all items from the catalog in parallel
        await Promise.all(
          items.map(async cartItem => {
            const { itemId, quantity = 1 } = cartItem;
            const key = (itemId || '').toString().trim();
            if (key) {
              const item = await findItemByIdOrTitle(key);
              if (item) {
                itemsToAdd.push({ item, quantity: Number(quantity) });
              } else {
                logger.warn(`Action failed: BATCH_ADD_TO_CART could not find item '${key}'`);
              }
            }
          })
        );
      }

      if (itemsToAdd.length > 0) {
        // Call the new batch function with all resolved items
        await addCartItems(userId, itemsToAdd);
        effects.cart = { updated: true };
      }
      break;
    }
    case 'REMOVE_FROM_CART': {
      const { itemId, quantity = 999 } = action.payload; // Default to removing all
      const key = (itemId || '').toString().trim();
      if (key) {
        const item = await findItemByIdOrTitle(key);
        if (item) {
          await removeCartItem(userId, item.id, quantity);
          effects.cart = { updated: true };
        } else {
           logger.warn(`Action failed: REMOVE_FROM_CART could not find item '${key}'`);
        }
      }
      break;
    }

    case 'CLEAR_CART': { // This could be a new action from the AI in the future
      await clearCart(userId);
      effects.cart = { updated: true };
      break;
    }

    case 'OPEN_CATEGORY':
    case 'SHOW_CART':
    case 'CHECKOUT': {
      // These actions are pure UI navigation. The assistant already produced
      // the correct 'effects'. We just pass them through.
      break;
    }
    
    case 'DESCRIBE_ITEM': {
        // This is primarily handled by the assistant's reply. The UI 'highlight' effect
        // is passed through from the assistant's response.
        break;
    }

    case 'SMALL_TALK':
    default:
      // No database-side effects for small talk.
      break;
  }

  return { effects };
}