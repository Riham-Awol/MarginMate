import { describe, expect, it } from 'vitest';
import { dec, moneyString, round2, round4, sum, unitCostString, MONEY_PATTERN } from '../../src/utils/money.js';

describe('money helpers (decimal-safe)', () => {
  it('avoids floating point error', () => {
    expect(sum(['0.10', '0.20']).toFixed(2)).toBe('0.30');
    expect(0.1 + 0.2).not.toBe(0.3); // the reason this module exists
  });

  it('rounds half away from zero to 2 dp', () => {
    expect(round2('1.005').toFixed(2)).toBe('1.01');
    expect(round2('2.675').toFixed(2)).toBe('2.68');
    expect(round2('-1.005').toFixed(2)).toBe('-1.01');
    expect(round2('1.004').toFixed(2)).toBe('1.00');
  });

  it('rounds unit costs to 4 dp', () => {
    expect(round4(dec('1000').div(3)).toFixed(4)).toBe('333.3333');
    expect(unitCostString('330')).toBe('330.0000');
  });

  it('serializes money as fixed 2 dp strings', () => {
    expect(moneyString('1250')).toBe('1250.00');
    expect(moneyString(null)).toBeNull();
    expect(moneyString('99999999999.99')).toBe('99999999999.99');
  });

  it('validates money strings', () => {
    expect(MONEY_PATTERN.test('1250.00')).toBe(true);
    expect(MONEY_PATTERN.test('1250.005')).toBe(false);
    expect(MONEY_PATTERN.test('1e5')).toBe(false);
  });
});
