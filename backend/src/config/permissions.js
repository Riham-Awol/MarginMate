// Role-based permissions. See docs/API.md §1.6.
// Members may carry overrides: { "grant": [...], "revoke": [...] } (never applied to OWNER).

export const PERMISSIONS = Object.freeze([
  'business.read',
  'business.manage',
  'staff.manage',
  'billing.manage',
  'audit.read',
  'products.read',
  'products.write',
  'inventory.adjust',
  'costs.read',
  'orders.read',
  'orders.write',
  'payments.write',
  'payments.void',
  'returns.write',
  'customers.read',
  'customers.write',
  'expenses.read',
  'expenses.write',
  'reports.read',
  'settings.manage',
]);

const MANAGER_EXCLUDED = new Set(['staff.manage', 'billing.manage']);

export const ROLE_PERMISSIONS = Object.freeze({
  OWNER: Object.freeze([...PERMISSIONS]),
  MANAGER: Object.freeze(PERMISSIONS.filter((p) => !MANAGER_EXCLUDED.has(p))),
  STAFF: Object.freeze([
    'business.read',
    'products.read',
    'orders.read',
    'orders.write',
    'payments.write',
    'customers.read',
    'customers.write',
  ]),
});

/** Permissions that may never be granted to a non-owner through overrides. */
const OWNER_ONLY = new Set(['staff.manage', 'billing.manage']);

/**
 * Effective permission set for a member.
 * @param {'OWNER'|'MANAGER'|'STAFF'} role
 * @param {{grant?: string[], revoke?: string[]}} [overrides]
 * @returns {Set<string>}
 */
export function effectivePermissions(role, overrides = {}) {
  const set = new Set(ROLE_PERMISSIONS[role] ?? []);
  if (role === 'OWNER') return set;
  for (const p of overrides?.grant ?? []) if (PERMISSIONS.includes(p) && !OWNER_ONLY.has(p)) set.add(p);
  for (const p of overrides?.revoke ?? []) set.delete(p);
  return set;
}
