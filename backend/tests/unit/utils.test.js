import { describe, expect, it } from 'vitest';
import { stableStringify, randomCode, sha256Hex } from '../../src/utils/crypto.js';
import { countryDefaults, isSupportedCurrency, isValidTimezone } from '../../src/utils/currency.js';
import { isUuid, newId } from '../../src/utils/ids.js';
import { decodeCursor, encodeCursor } from '../../src/utils/pagination.js';

describe('stableStringify', () => {
  it('is independent of key order and ignores undefined', () => {
    expect(stableStringify({ b: 1, a: { d: [1, { y: 2, x: 1 }], c: undefined } })).toBe(stableStringify({ a: { d: [1, { x: 1, y: 2 }] }, b: 1 }));
    expect(sha256Hex(stableStringify({ a: 1, b: 2 }))).toBe(sha256Hex(stableStringify({ b: 2, a: 1 })));
  });
});

describe('ids', () => {
  it('generates UUID v7 and validates v4/v7', () => {
    const id = newId();
    expect(id[14]).toBe('7');
    expect(isUuid(id)).toBe(true);
    expect(isUuid('2f1b6c1e-7d1a-4c8e-9f00-1a2b3c4d5e6f')).toBe(true);
    expect(isUuid('not-a-uuid')).toBe(false);
  });
  it('random codes avoid ambiguous characters', () => {
    expect(randomCode(200)).toMatch(/^[A-HJ-NP-Z2-9]+$/);
  });
});

describe('currency defaults', () => {
  it('defaults Ethiopia to ETB, Addis Ababa time and Amharic', () => {
    expect(countryDefaults('ET')).toEqual({ currency: 'ETB', timezone: 'Africa/Addis_Ababa', locale: 'am' });
  });
  it('has no currency default for unknown countries', () => {
    expect(countryDefaults('ZZ').currency).toBeNull();
  });
  it('validates currencies and timezones', () => {
    expect(isSupportedCurrency('ETB')).toBe(true);
    expect(isSupportedCurrency('XXX')).toBe(false);
    expect(isValidTimezone('Africa/Addis_Ababa')).toBe(true);
    expect(isValidTimezone('Mars/Olympus')).toBe(false);
  });
});

describe('cursor', () => {
  it('round-trips and rejects garbage', () => {
    expect(decodeCursor(encodeCursor({ a: 1 }))).toEqual({ a: 1 });
    expect(() => decodeCursor('%%%')).toThrow();
  });
});
