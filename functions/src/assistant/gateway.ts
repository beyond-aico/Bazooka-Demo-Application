// src/assistant/gateway.ts
import { createSecretKey } from 'crypto';
import { SignJWT } from 'jose';
import fetch from 'node-fetch';
import { loadConfig } from '../config';
import type { AssistantDecision, AssistantAction } from '../types';

const cfg = loadConfig();
const BASE = (cfg?.assistant?.base_url as string) || '';
const SECRET = (cfg?.assistant?.jwt_secret as string) || '';
const AUD = (cfg?.assistant?.audience as string) || 'assistant-api';
const ISS = (cfg?.assistant?.issuer as string) || 'bazooka-backend';

function requireConfig() {
  if (/\/api($|\/)/i.test(BASE)) {
    throw new Error('ASSISTANT_BASE_URL must point to the Assistant service (e.g., http://localhost:8088), not the Bazooka functions URL.');
  }
  if (!BASE || !SECRET) throw new Error('Assistant config missing: base_url and jwt_secret are required');
}

async function mintJwt(sub: string) {
  const key = createSecretKey(Buffer.from(SECRET, 'utf8'));
  const now = Math.floor(Date.now() / 1000);
  return await new SignJWT({ app: 'bazooka-mobile' })
    .setProtectedHeader({ alg: 'HS256', typ: 'JWT' })
    .setIssuedAt(now)
    .setExpirationTime(now + 300) // 5-minute expiry
    .setIssuer(ISS)
    .setAudience(AUD)
    .setSubject(sub)
    .sign(key);
}

async function postJson(url: string, token: string, body: any): Promise<any> {
  const res = await fetch(url, {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: `Bearer ${token}` },
    body: JSON.stringify(body),
  });
  const text = await res.text();
  try {
    return JSON.parse(text);
  } catch {
    console.error(`[ASSISTANT GATEWAY] Invalid JSON response from ${url}:`, text);
    throw new Error(`Assistant service returned invalid JSON.`);
  }
}

export async function callAssistantDrive(message: string, userId: string): Promise<AssistantDecision> {
  requireConfig();
  const token = await mintJwt(userId);
  const base = BASE.replace(/\/+$/, '');
  const body = { message, user: { id: userId } };
  const url = `${base}/v1/assistant/drive`;

  const rawResponse = await postJson(url, token, body);

  // --- START: THIS IS THE CORRECTED LOGIC ---
  const hasValidAction =
    Array.isArray(rawResponse.actions) &&
    rawResponse.actions.length > 0 &&
    typeof rawResponse.actions[0]?.type === 'string';

  const decision: AssistantDecision = {
    ok: rawResponse.ok ?? true,
    reply: rawResponse.reply ?? '',
    effects: rawResponse.effects ?? {},
    // Take the FIRST action from the array, or fall back to SMALL_TALK.
    action: hasValidAction ? (rawResponse.actions[0] as AssistantAction) : { type: 'SMALL_TALK', payload: {} },
    trace: { ...(rawResponse.trace || {}), hitUrl: url, actionWasValid: hasValidAction },
  };
  // --- END: CORRECTED LOGIC ---

  return decision;
}
