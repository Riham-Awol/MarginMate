// Default plan catalogue (seeded into the database; the database is the source of truth at runtime).
// Values are pricing hypotheses — see docs/SUBSCRIPTIONS.md. Change them in the DB, not in code.

const FREE = {
  maxActiveProducts: 30,
  maxStaff: 0,
  maxLocations: 1,
  maxDevices: 1,
  historyDays: 30,
  features: {
    variants: false,
    advancedAnalytics: false,
    exports: false,
    customerBalances: false,
    pushAlerts: false,
    staff: false,
    staffActivity: false,
    multiLocation: false,
  },
};

const PRO = {
  maxActiveProducts: null,
  maxStaff: 0,
  maxLocations: 1,
  maxDevices: 3,
  historyDays: null,
  features: { ...FREE.features, variants: true, advancedAnalytics: true, exports: true, customerBalances: true, pushAlerts: true },
};

const BUSINESS = {
  maxActiveProducts: null,
  maxStaff: 5,
  maxLocations: 5,
  maxDevices: 10,
  historyDays: null,
  features: { ...PRO.features, staff: true, staffActivity: true, multiLocation: true },
};

export const DEFAULT_PLANS = [
  {
    code: 'FREE',
    name: 'Free',
    description: 'For getting started: products, sales, orders and expenses.',
    entitlements: FREE,
    trialDays: 0,
    sortOrder: 0,
    prices: [
      { region: 'ET', currency: 'ETB', amount: '0.00' },
      { region: 'INTL', currency: 'USD', amount: '0.00' },
    ],
  },
  {
    code: 'PRO',
    name: 'Pro',
    description: 'Unlimited products, full history, analytics, exports and customer balances.',
    entitlements: PRO,
    trialDays: 14,
    sortOrder: 1,
    prices: [
      { region: 'ET', currency: 'ETB', amount: '199.00' },
      { region: 'INTL', currency: 'USD', amount: '3.99' },
    ],
  },
  {
    code: 'BUSINESS',
    name: 'Business',
    description: 'Everything in Pro plus staff accounts, permissions and multiple locations.',
    entitlements: BUSINESS,
    trialDays: 14,
    sortOrder: 2,
    prices: [
      { region: 'ET', currency: 'ETB', amount: '499.00' },
      { region: 'INTL', currency: 'USD', amount: '8.99' },
    ],
  },
];

/** The plan that applies when a business has no current paid subscription. */
export const FALLBACK_PLAN_CODE = 'FREE';

/** Which plan first unlocks each feature (used in FEATURE_NOT_IN_PLAN errors). */
export function lowestPlanWith(feature) {
  return DEFAULT_PLANS.find((p) => p.entitlements.features[feature])?.code ?? null;
}

export const SYSTEM_EXPENSE_CATEGORIES = [
  { nameKey: 'expenseCategory.productPurchases', name: 'Product purchases', kind: 'INVENTORY', icon: 'inventory' },
  { nameKey: 'expenseCategory.packaging', name: 'Packaging', kind: 'DIRECT', icon: 'package' },
  { nameKey: 'expenseCategory.delivery', name: 'Delivery', kind: 'DIRECT', icon: 'truck' },
  { nameKey: 'expenseCategory.advertising', name: 'Advertising', kind: 'OPERATING', icon: 'megaphone' },
  { nameKey: 'expenseCategory.rent', name: 'Rent', kind: 'OPERATING', icon: 'home' },
  { nameKey: 'expenseCategory.internet', name: 'Internet', kind: 'OPERATING', icon: 'wifi' },
  { nameKey: 'expenseCategory.electricity', name: 'Electricity', kind: 'OPERATING', icon: 'bolt' },
  { nameKey: 'expenseCategory.salaries', name: 'Salaries', kind: 'OPERATING', icon: 'people' },
  { nameKey: 'expenseCategory.transportation', name: 'Transportation', kind: 'OPERATING', icon: 'car' },
  { nameKey: 'expenseCategory.equipment', name: 'Equipment', kind: 'OPERATING', icon: 'tools' },
  { nameKey: 'expenseCategory.other', name: 'Other', kind: 'OPERATING', icon: 'more' },
];

/** Payment methods created for every new business. */
export function defaultPaymentMethods(countryCode) {
  const methods = [
    { name: 'Cash', type: 'CASH' },
    { name: 'Bank transfer', type: 'BANK_TRANSFER' },
  ];
  if (countryCode === 'ET') {
    methods.push({ name: 'telebirr', type: 'MOBILE_MONEY' }, { name: 'CBE Birr', type: 'MOBILE_MONEY' });
  } else {
    methods.push({ name: 'Mobile money', type: 'MOBILE_MONEY' });
  }
  methods.push({ name: 'Other', type: 'OTHER' });
  return methods.map((m, i) => ({ ...m, sortOrder: i }));
}
