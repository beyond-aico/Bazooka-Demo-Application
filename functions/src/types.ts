export type AssistantAction =
  | { type: 'OPEN_CATEGORY'; payload: { category: string } }
  | { type: 'ADD_TO_CART'; payload: { itemId: string; quantity: number; name?: string } }
  | { type: 'BATCH_ADD_TO_CART'; payload: { items: Array<{ itemId: string; name: string; quantity: number }> } }
  | { type: 'REMOVE_FROM_CART'; payload: { itemId: string; name?: string; quantity: number } }
  | { type: 'CLEAR_CART'; payload: {} }
  | { type: 'CHECKOUT'; payload?: {} }
  | { type: 'SHOW_CART'; payload?: {} }
  | { type: 'DESCRIBE_ITEM'; payload?: {} }
  | { type: 'SMALL_TALK'; payload?: { intent?: string } };

export interface AssistantDecision {
  ok?: boolean;
  reply?: string;
  action?: AssistantAction | null;
  effects?: any;
  trace?: any;
}

export interface DriveRequestBody {
  message: string;
  user?: { id: string };
  userId?: string;
}