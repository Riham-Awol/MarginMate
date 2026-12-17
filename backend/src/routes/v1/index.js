import { Router } from 'express';
import { systemRouter } from './systemRoutes.js';
import { authRouter } from './authRoutes.js';
import { businessRouter } from './businessRoutes.js';

export const v1Router = Router();
v1Router.use(systemRouter);
v1Router.use(authRouter);
v1Router.use(businessRouter);
