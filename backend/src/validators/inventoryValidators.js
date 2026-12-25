import { z } from '../openapi/registry.js';
import { uuid, money, paginationQuery } from '../openapi/common.js';
import { unitCost, STOCK_STATUSES } from './catalogValidators.js';

export const ADJUSTMENT_REASONS = ['DAMAGED', 'LOST', 'COUNT_CORRECTION', 'FOUND', 'OTHER'];

export const purchaseParams = z.object({ businessId: uuid, purchaseId: uuid });

export const adjustmentBody = z
  .object({
    variantId: uuid,
    locationId: uuid.optional().openapi({ description: 'Defaults to the main location' }),
    quantityDelta: z.number().int().min(-1_000_000).max(1_000_000).refine((v) => v !== 0, 'Must not be 0').optional(),
    countedQuantity: z.number().int().min(0).max(1_000_000).optional().openapi({ description: 'Physical count; the difference is recorded' }),
    reason: z.enum(ADJUSTMENT_REASONS),
    notes: z.string().trim().max(1000).optional(),
    occurredAt: z.iso.datetime({ offset: true }).optional(),
  })
  .strict()
  .refine((b) => (b.quantityDelta === undefined) !== (b.countedQuantity === undefined), {
    message: 'Send exactly one of quantityDelta or countedQuantity',
    path: ['quantityDelta'],
  })
  .openapi('StockAdjustmentRequest');

export const purchaseBody = z
  .object({
    id: uuid.optional(),
    supplierId: uuid.nullable().optional(),
    locationId: uuid.optional(),
    receivedAt: z.iso.datetime({ offset: true }).optional(),
    notes: z.string().trim().max(2000).optional(),
    items: z
      .array(z.object({ variantId: uuid, quantity: z.number().int().min(1).max(1_000_000), unitCost }).strict())
      .min(1)
      .max(200),
    payment: z
      .object({
        amount: money.refine((v) => !v.startsWith('-') && Number(v) !== 0, 'Must be greater than 0'),
        paymentMethodId: uuid,
        reference: z.string().trim().max(120).optional(),
      })
      .strict()
      .optional()
      .openapi({ description: 'Money paid to the supplier now (cash-out, not an operating expense). Omit if unpaid.' }),
  })
  .strict()
  .openapi('CreatePurchaseRequest');

export const listPurchasesQuery = paginationQuery.extend({ supplierId: uuid.optional() });
export const movementsQuery = paginationQuery;
export const movementSummaryQuery = z.object({
  days: z.coerce.number().int().min(1).max(90).default(30).openapi({ description: 'Days to cover, ending today in the business timezone' }),
});
export const inventoryQuery = paginationQuery.extend({
  stockStatus: z
    .string()
    .optional()
    .transform((v) => (v ? v.toUpperCase().split(',') : undefined))
    .pipe(z.array(z.enum(STOCK_STATUSES)).optional()),
  q: z.string().trim().max(80).optional(),
});

export const MovementSchema = z
  .object({
    id: z.string().uuid(),
    variantId: z.string().uuid(),
    locationId: z.string().uuid(),
    type: z.string(),
    bucket: z.string(),
    quantity: z.number().int(),
    quantityBefore: z.number().int(),
    quantityAfter: z.number().int(),
    unitCost: z.string().nullable().optional().openapi({ description: 'Only with costs.read' }),
    referenceType: z.string(),
    referenceId: z.string().nullable(),
    reason: z.string().nullable(),
    notes: z.string().nullable(),
    createdById: z.string().nullable(),
    createdByName: z.string().nullable(),
    occurredAt: z.string(),
  })
  .openapi('StockMovement');

export const InventoryRowSchema = z
  .object({
    variantId: z.string().uuid(),
    productId: z.string().uuid(),
    productName: z.string(),
    variantName: z.string(),
    isDefaultVariant: z.boolean(),
    sku: z.string().nullable(),
    onHand: z.number().int(),
    reserved: z.number().int(),
    available: z.number().int(),
    quarantine: z.number().int(),
    lowStockThreshold: z.number().int(),
    status: z.enum(STOCK_STATUSES),
    avgUnitCost: z.string().optional(),
    stockValue: z.string().optional(),
  })
  .openapi('InventoryRow');

export const AdjustmentResultSchema = z
  .object({ movement: MovementSchema.nullable(), stock: InventoryRowSchema })
  .openapi('StockAdjustmentResult');

export const ValuationSchema = z
  .object({
    currency: z.string(),
    totalUnits: z.number().int(),
    stockValue: z.string(),
    quarantineUnits: z.number().int(),
    quarantineValue: z.string(),
    variantsWithStock: z.number().int(),
    variantsWithNegativeStock: z.number().int(),
    variantsMissingCost: z.number().int(),
  })
  .openapi('InventoryValuation');

export const MovementSummarySchema = z
  .object({
    timezone: z.string(),
    days: z.array(
      z.object({
        date: z.string().openapi({ example: '2026-12-25' }),
        added: z.number().int().openapi({ description: 'Units that came in: purchases, returns, found, counted up. Opening stock is not included' }),
        removed: z.number().int().openapi({ description: 'Units that went out, as a positive number: sales, damaged, lost, counted down' }),
      }),
    ),
  })
  .openapi('StockMovementSummary');

export const PurchaseSchema = z
  .object({
    id: z.string().uuid(),
    poNumber: z.string(),
    status: z.string(),
    supplierId: z.string().uuid().nullable(),
    supplierName: z.string().nullable(),
    currency: z.string(),
    totalCost: z.string(),
    amountPaid: z.string(),
    balanceDue: z.string(),
    receivedAt: z.string().nullable(),
    notes: z.string().nullable(),
    items: z.array(
      z.object({
        id: z.string().uuid(),
        variantId: z.string().uuid(),
        productName: z.string(),
        variantName: z.string(),
        quantity: z.number().int(),
        unitCost: z.string(),
        lineTotal: z.string(),
      }),
    ),
    createdAt: z.string(),
  })
  .openapi('Purchase');
