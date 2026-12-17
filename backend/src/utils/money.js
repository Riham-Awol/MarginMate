// Decimal-safe money helpers. Never use JavaScript numbers for money.
// Rules: docs/FINANCIAL_RULES.md §1.
import { Prisma } from '@prisma/client';

const Decimal = Prisma.Decimal;
// ROUND_HALF_UP in decimal.js rounds half away from zero (commercial rounding).
const D = Decimal.clone({ precision: 40, rounding: Decimal.ROUND_HALF_UP });

export const MONEY_PATTERN = /^-?\d{1,12}(\.\d{1,2})?$/;
export const UNIT_COST_PATTERN = /^\d{1,10}(\.\d{1,4})?$/;

/** @param {string|number|import('decimal.js').Decimal} v */
export const dec = (v) => new D(v ?? 0);

/** Round to currency minor units (2 dp). */
export const round2 = (v) => dec(v).toDecimalPlaces(2, D.ROUND_HALF_UP);

/** Round unit costs (4 dp). */
export const round4 = (v) => dec(v).toDecimalPlaces(4, D.ROUND_HALF_UP);

/** Serialize an amount for the API: always a string with 2 dp. */
export const moneyString = (v) => (v === null || v === undefined ? null : round2(v).toFixed(2));

/** Serialize a unit cost for the API: string with 4 dp. */
export const unitCostString = (v) => (v === null || v === undefined ? null : round4(v).toFixed(4));

export const sum = (values) => values.reduce((acc, v) => acc.plus(dec(v)), dec(0));
