import express from 'express';
import { registry, bearerAuth, z } from '../openapi/registry.js';
import { ErrorResponse, envelope, idempotencyHeader } from '../openapi/common.js';
import { validate } from '../middleware/validate.js';
import { requireAuth } from '../middleware/auth.js';
import { businessScope, requirePermission, requireFeature } from '../middleware/businessScope.js';
import { apiLimiter } from '../middleware/rateLimit.js';

const ERROR_DESCRIPTIONS = {
  400: 'Validation error',
  401: 'Not signed in or session expired',
  403: 'Not allowed (role or plan)',
  404: 'Not found (or not a member of this business)',
  409: 'Conflict (duplicate, version or idempotency)',
  413: 'File too large',
  422: 'Business rule violation',
  429: 'Rate limited',
};

const toOpenApiPath = (path) => path.replace(/:([A-Za-z0-9_]+)/g, '{$1}');

/**
 * Declares a route once: mounts the Express middleware chain AND registers its OpenAPI docs,
 * so documentation cannot drift from validation.
 *
 * @param {import('express').Router} router
 * @param {{
 *   method: 'get'|'post'|'patch'|'put'|'delete', path: string, summary: string, tags: string[],
 *   auth?: boolean, business?: boolean, permissions?: string[], feature?: string, idempotent?: boolean,
 *   limiters?: import('express').RequestHandler[],
 *   request?: { params?: any, query?: any, body?: any },
 *   response?: { status?: number, data?: any, description?: string },
 *   raw?: { types: string[], maxBytes: number },
 *   errors?: number[], description?: string,
 *   handler: import('express').RequestHandler,
 * }} spec
 */
export function defineRoute(router, spec) {
  const {
    method,
    path,
    auth = true,
    business = false,
    permissions = [],
    feature,
    idempotent = false,
    limiters = [],
    request = {},
    response = {},
    errors = [],
    raw,
  } = spec;

  const chain = [...limiters];
  if (auth) chain.push(requireAuth, apiLimiter);
  if (business) chain.push(businessScope);
  if (permissions.length) chain.push(requirePermission(...permissions));
  if (feature) chain.push(requireFeature(feature));
  // Binary uploads are read only after the caller is authenticated and allowed.
  if (raw) chain.push(express.raw({ type: raw.types, limit: raw.maxBytes }));
  chain.push(validate({ ...request, headers: idempotent ? idempotencyHeader : undefined }));
  router[method](path, ...chain, spec.handler);

  const status = response.status ?? 200;
  const errorCodes = new Set([...(raw ? [413] : []), ...(request.body || request.query || request.params || idempotent ? [400] : []), ...(auth ? [401] : []), ...(business ? [404] : []), ...(permissions.length || feature ? [403] : []), ...(auth ? [429] : []), ...errors]);

  registry.registerPath({
    method,
    path: toOpenApiPath(path),
    summary: spec.summary,
    description: spec.description,
    tags: spec.tags,
    security: auth ? [{ [bearerAuth.name]: [] }] : [],
    request: {
      params: request.params,
      query: request.query,
      headers: idempotent ? idempotencyHeader : undefined,
      body: raw
        ? { content: Object.fromEntries(raw.types.map((t) => [t, { schema: z.string().openapi({ format: 'binary' }) }])) }
        : request.body
          ? { content: { 'application/json': { schema: request.body } } }
          : undefined,
    },
    responses: {
      [status]: response.data
        ? { description: response.description ?? 'Success', content: { 'application/json': { schema: envelope(response.data) } } }
        : { description: response.description ?? 'Success (no content)' },
      ...Object.fromEntries(
        [...errorCodes].sort().map((code) => [code, { description: ERROR_DESCRIPTIONS[code] ?? 'Error', content: { 'application/json': { schema: ErrorResponse } } }]),
      ),
    },
  });
}
