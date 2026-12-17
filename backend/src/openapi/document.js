import { OpenApiGeneratorV3 } from '@asteasolutions/zod-to-openapi';
import { registry } from './registry.js';

let cached;

/** Builds the OpenAPI 3 document from every registered route (after routes are loaded). */
export function openApiDocument() {
  cached ??= new OpenApiGeneratorV3(registry.definitions).generateDocument({
    openapi: '3.0.3',
    info: {
      title: 'MarginMate API',
      version: '1.0.0',
      description:
        'REST API for MarginMate. Money values are strings with 2 decimal places; unit costs have 4. ' +
        'Every mutating financial request requires an `Idempotency-Key` header (UUID). ' +
        'Errors: `{ "error": { "code", "message", "details", "requestId" } }`.',
    },
    servers: [{ url: '/api/v1' }],
  });
  return cached;
}
