import { Request, Response, NextFunction } from 'express';

export function readUserId(req: Request, _res: Response, next: NextFunction) {
  (req as any).userId = req.headers['x-user-id'] || req.body?.user?.id || req.body?.userId || 'dev-user';
  next();
}
