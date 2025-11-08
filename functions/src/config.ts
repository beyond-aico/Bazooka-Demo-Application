import * as functions from 'firebase-functions';
import { readFileSync, existsSync } from 'fs';
import * as path from 'path';

const DEBUG = true;

function deepMerge(b: any, a: any) {
  if (!a) return b || {};
  b = b || {};
  for (const k of Object.keys(a)) {
    const v = a[k];
    if (v && typeof v === 'object' && !Array.isArray(v)) b[k] = deepMerge(b[k], v);
    else if (v !== undefined && v !== null) b[k] = v;
  }
  return b;
}

export function loadConfig() {
  let cfg: any = {};
  try {
    const fx = functions as any;
    if (typeof fx.config === 'function') cfg = fx.config() || {};
  } catch {}
  const fromEnv = {
    assistant: {
      base_url: process.env.ASSISTANT_BASE_URL,
      jwt_secret: process.env.ASSISTANT_JWT_SECRET,
      audience: process.env.ASSISTANT_AUDIENCE || 'assistant-api',
      issuer: process.env.ASSISTANT_ISSUER || 'bazooka-backend',
    },
  };
  cfg = deepMerge(cfg, fromEnv);

  const hasEssentials = cfg?.assistant?.base_url && cfg?.assistant?.jwt_secret;
  if (!hasEssentials) {
    const candidates = [
      path.join(process.cwd(), 'functions', '.runtimeconfig.json'),
      path.join(__dirname, '..', '.runtimeconfig.json'),
    ];
    for (const p of candidates) {
      try {
        const ex = existsSync(p);
        if (DEBUG) console.log('[config] probe', p, 'exists=', ex);
        if (ex) {
          const json = JSON.parse(readFileSync(p, 'utf8'));
          cfg = deepMerge(json, cfg);
          break;
        }
      } catch {}
    }
  }
  return cfg;
}
