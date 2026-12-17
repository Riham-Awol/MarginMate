import { describe, expect, it } from 'vitest';
import { effectivePermissions, PERMISSIONS, ROLE_PERMISSIONS } from '../../src/config/permissions.js';

describe('effectivePermissions', () => {
  it('gives the owner every permission and ignores overrides', () => {
    const p = effectivePermissions('OWNER', { revoke: ['costs.read'] });
    expect([...p].sort()).toEqual([...PERMISSIONS].sort());
  });

  it('managers cannot manage staff or billing', () => {
    const p = effectivePermissions('MANAGER');
    expect(p.has('staff.manage')).toBe(false);
    expect(p.has('billing.manage')).toBe(false);
    expect(p.has('expenses.write')).toBe(true);
  });

  it('staff cannot see costs by default', () => {
    expect(effectivePermissions('STAFF').has('costs.read')).toBe(false);
    expect(ROLE_PERMISSIONS.STAFF).toContain('orders.write');
  });

  it('applies grant/revoke overrides but never grants owner-only permissions', () => {
    const p = effectivePermissions('STAFF', { grant: ['costs.read', 'staff.manage', 'billing.manage', 'bogus'], revoke: ['payments.write'] });
    expect(p.has('costs.read')).toBe(true);
    expect(p.has('staff.manage')).toBe(false);
    expect(p.has('billing.manage')).toBe(false);
    expect(p.has('bogus')).toBe(false);
    expect(p.has('payments.write')).toBe(false);
  });
});
