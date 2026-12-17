import { describe, expect, it } from 'vitest';
import { api } from '../helpers/api.js';

describe('system endpoints', () => {
  it('reports liveness and readiness', async () => {
    expect((await api().get('/api/v1/health')).body.data).toEqual({ status: 'ok' });
    expect((await api().get('/api/v1/health/ready')).body.data).toEqual({ status: 'ok', database: 'ok' });
  });

  it('serves client configuration', async () => {
    const res = await api().get('/api/v1/meta/app-config');
    expect(res.status).toBe(200);
    expect(res.body.data.locales).toEqual(['en', 'am']);
    expect(res.body.data.currencies.find((c) => c.code === 'ETB')).toMatchObject({ minorUnits: 2 });
  });

  it('returns structured 404s, echoes safe request ids and hides the framework', async () => {
    const res = await api().get('/api/v1/nope').set('X-Request-Id', 'abc-123');
    expect(res.status).toBe(404);
    expect(res.body.error).toMatchObject({ code: 'ROUTE_NOT_FOUND', requestId: 'abc-123' });
    expect(res.headers['x-request-id']).toBe('abc-123');
    expect(res.headers['x-powered-by']).toBeUndefined();
    const unsafe = await api().get('/api/v1/health').set('X-Request-Id', '<script>');
    expect(unsafe.headers['x-request-id']).not.toBe('<script>');
  });

  it('rejects malformed JSON with a 400', async () => {
    const res = await api().post('/api/v1/auth/login').set('Content-Type', 'application/json').send('{"email":');
    expect(res.status).toBe(400);
    expect(res.body.error.code).toBe('INVALID_JSON');
  });

  it('publishes an OpenAPI document covering every route', async () => {
    const res = await api().get('/api/docs.json');
    expect(res.status).toBe(200);
    expect(res.body.openapi).toBe('3.0.3');
    for (const path of ['/auth/register', '/auth/refresh', '/businesses/{businessId}', '/businesses/{businessId}/members', '/subscription-plans']) {
      expect(res.body.paths[path]).toBeDefined();
    }
  });

  it('lists the plan catalogue with configurable ETB and USD prices', async () => {
    const et = await api().get('/api/v1/subscription-plans?region=ET');
    expect(et.body.data.map((p) => p.code)).toEqual(['FREE', 'PRO', 'BUSINESS']);
    expect(et.body.data[1].prices[0]).toMatchObject({ currency: 'ETB', amount: '199.00' });
    const intl = await api().get('/api/v1/subscription-plans?region=INTL');
    expect(intl.body.data[2].prices[0]).toMatchObject({ currency: 'USD', amount: '8.99' });
  });
});
