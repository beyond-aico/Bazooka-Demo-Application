import * as functions from 'firebase-functions';
import express from 'express';
import cors from 'cors';
import routes from './http/routes';
import { errorMiddleware } from './middleware/error';

const app = express();
app.use(cors({ origin: true }));
app.use(express.json({ limit: '25mb' }));
app.use(express.text({ type: 'text/*', limit: '25mb' }));

app.use(routes);
app.use(errorMiddleware);

export const api = functions.https.onRequest(app);
