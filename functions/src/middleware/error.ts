import { Request, Response, NextFunction } from 'express';

export function errorMiddleware(err: any, _req: Request, res: Response, _next: NextFunction) {
  console.error('[error]', err);
  res.status(500).json({ ok: false, error: String(err?.message ?? err) });
}
