import { describe, expect, it } from 'vitest';
import { weightedAverage } from '../../src/services/inventoryService.js';
import { stockStatus, summarizeLevels } from '../../src/services/stockService.js';
import { sniffImage } from '../../src/services/fileService.js';

describe('weighted average cost (FINANCIAL_RULES §4)', () => {
  it('matches the worked example (test vector inventory-01)', () => {
    expect(weightedAverage(10, '300.0000', 10, '360.0000').toFixed(4)).toBe('330.0000');
    expect(weightedAverage(20, '330.0000', 7, '400.0000').toFixed(4)).toBe('348.1481'); // 9400 / 27
  });
  it('restarts at the new cost when stock is zero or negative', () => {
    expect(weightedAverage(0, '999', 5, '120.5000').toFixed(4)).toBe('120.5000');
    expect(weightedAverage(-3, '100', 10, '200.0000').toFixed(4)).toBe('200.0000');
  });
  it('rounds half away from zero at 4 dp without float drift', () => {
    expect(weightedAverage(3, '100', 4, '101').toFixed(4)).toBe('100.5714');
    expect(weightedAverage(1, '0.1', 2, '0.2').toFixed(4)).toBe('0.1667');
    expect(weightedAverage(1, '0.00005', 1, '0.0000').toFixed(4)).toBe('0.0000');
    expect(weightedAverage(1, '0.0001', 1, '0.0000').toFixed(4)).toBe('0.0001'); // 0.00005 → 0.0001
  });
});

describe('stock status', () => {
  it('derives IN / LOW / OUT', () => {
    expect(stockStatus(0, 0)).toBe('OUT');
    expect(stockStatus(-2, 5)).toBe('OUT');
    expect(stockStatus(3, 3)).toBe('LOW');
    expect(stockStatus(4, 3)).toBe('IN');
    expect(stockStatus(1, 0)).toBe('IN');
  });
  it('sums levels across locations and subtracts reservations', () => {
    expect(summarizeLevels([{ onHand: 5, reserved: 2, quarantine: 1 }, { onHand: 3, reserved: 0, quarantine: 0 }], 6)).toEqual({ onHand: 8, reserved: 2, available: 6, quarantine: 1, status: 'LOW' });
  });
});

describe('image sniffing', () => {
  it('recognises JPEG, PNG and WebP by content, not by name', () => {
    expect(sniffImage(Buffer.from([0xff, 0xd8, 0xff, 0xe0]))?.mime).toBe('image/jpeg');
    expect(sniffImage(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0]))?.mime).toBe('image/png');
    expect(sniffImage(Buffer.from('RIFF0000WEBPVP8 '))?.mime).toBe('image/webp');
    expect(sniffImage(Buffer.from('GIF89a'))).toBeNull();
    expect(sniffImage(Buffer.from('<svg'))).toBeNull();
  });
});
