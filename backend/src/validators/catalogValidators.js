import { z } from '../openapi/registry.js';
import { uuid, money, paginationQuery } from '../openapi/common.js';
import { UNIT_COST_PATTERN } from '../utils/money.js';
import { email, phone } from './authValidators.js';

export const unitCost = z.string().regex(UNIT_COST_PATTERN, 'Use a decimal string with up to 4 decimals, e.g. "300.0000"');
const code = z.string().trim().min(1).max(64).regex(/^[\w\-./ ]+$/, 'Letters, digits and - _ . / only');
const nonNegativeMoney = money.refine((v) => !v.startsWith('-'), 'Must not be negative');
const quantity = z.number().int().min(0).max(1_000_000);
const attributes = z.record(z.string().trim().min(1).max(40), z.string().trim().max(60)).refine((a) => Object.keys(a).length <= 5, 'At most 5 attributes');

export const businessParams = z.object({ businessId: uuid });
export const categoryParams = businessParams.extend({ categoryId: uuid });
export const supplierParams = businessParams.extend({ supplierId: uuid });
export const productParams = businessParams.extend({ productId: uuid });
export const variantParams = businessParams.extend({ variantId: uuid });

// ── Categories ──
export const createCategoryBody = z
  .object({ id: uuid.optional(), name: z.string().trim().min(1).max(80), sortOrder: z.number().int().min(0).max(10_000).optional() })
  .strict()
  .openapi('CreateCategoryRequest');
export const updateCategoryBody = z
  .object({ version: z.number().int().positive(), name: z.string().trim().min(1).max(80).optional(), sortOrder: z.number().int().min(0).max(10_000).optional() })
  .strict()
  .openapi('UpdateCategoryRequest');
export const CategorySchema = z
  .object({ id: z.string().uuid(), name: z.string(), sortOrder: z.number().int(), productCount: z.number().int(), version: z.number().int(), updatedAt: z.string() })
  .openapi('Category');

// ── Suppliers ──
const supplierFields = {
  name: z.string().trim().min(1).max(120),
  phone: phone.nullable().optional(),
  email: email.nullable().optional(),
  address: z.string().trim().max(500).nullable().optional(),
  notes: z.string().trim().max(2000).nullable().optional(),
};
export const createSupplierBody = z.object({ id: uuid.optional(), ...supplierFields }).strict().openapi('CreateSupplierRequest');
export const updateSupplierBody = z
  .object({ version: z.number().int().positive(), ...supplierFields, name: supplierFields.name.optional() })
  .strict()
  .openapi('UpdateSupplierRequest');
export const listSuppliersQuery = z.object({ q: z.string().trim().max(80).optional() });
export const SupplierSchema = z
  .object({
    id: z.string().uuid(),
    name: z.string(),
    phone: z.string().nullable(),
    email: z.string().nullable(),
    address: z.string().nullable(),
    notes: z.string().nullable(),
    version: z.number().int(),
    updatedAt: z.string(),
  })
  .openapi('Supplier');

// ── Products & variants ──
const variantFields = {
  name: z.string().trim().min(1).max(120),
  attributes: attributes.optional(),
  sku: code.nullable().optional(),
  barcode: code.nullable().optional(),
  sellingPrice: nonNegativeMoney,
  purchaseCost: unitCost.optional().openapi({ description: 'Expected cost per unit (4 dp). Becomes the average cost until stock is purchased.' }),
  lowStockThreshold: quantity.optional(),
};

export const newVariantBody = z
  .object({
    id: uuid.optional(),
    ...variantFields,
    initialStock: quantity.optional().openapi({ description: 'Units already in stock (recorded as INITIAL at purchaseCost; not a cash purchase).' }),
  })
  .strict()
  .openapi('NewVariant');

export const createProductBody = z
  .object({
    id: uuid.optional(),
    name: z.string().trim().min(1).max(160),
    description: z.string().trim().max(2000).nullable().optional(),
    categoryId: uuid.nullable().optional(),
    supplierId: uuid.nullable().optional(),
    imageFileId: uuid.nullable().optional(),
    variants: z
      .array(newVariantBody)
      .min(1)
      .max(100)
      .openapi({ description: 'At least one. A simple product has one variant (the default). More than one needs the `variants` plan feature.' }),
  })
  .strict()
  .openapi('CreateProductRequest');

export const updateProductBody = z
  .object({
    version: z.number().int().positive(),
    name: z.string().trim().min(1).max(160).optional(),
    description: z.string().trim().max(2000).nullable().optional(),
    categoryId: uuid.nullable().optional(),
    supplierId: uuid.nullable().optional(),
    imageFileId: uuid.nullable().optional(),
  })
  .strict()
  .openapi('UpdateProductRequest');

export const updateVariantBody = z
  .object({
    version: z.number().int().positive(),
    ...Object.fromEntries(Object.entries(variantFields).map(([k, v]) => [k, v.optional()])),
    isArchived: z.boolean().optional(),
  })
  .strict()
  .openapi('UpdateVariantRequest');

export const STOCK_STATUSES = ['IN', 'LOW', 'OUT'];
export const listProductsQuery = paginationQuery.extend({
  q: z.string().trim().max(80).optional().openapi({ description: 'Name (fuzzy), SKU or barcode' }),
  categoryId: uuid.optional(),
  supplierId: uuid.optional(),
  stockStatus: z
    .string()
    .optional()
    .transform((v) => (v ? v.toUpperCase().split(',') : undefined))
    .pipe(z.array(z.enum(STOCK_STATUSES)).optional())
    .openapi({ description: 'Comma-separated: in, low, out' }),
  archived: z.enum(['true', 'false']).default('false').transform((v) => v === 'true'),
  sort: z.enum(['name', '-name', 'price', '-price', 'quantity', '-quantity', 'createdAt', '-createdAt']).default('name'),
});

export const lookupQuery = z.object({ code: code.openapi({ description: 'Barcode or SKU (exact match)' }) });

export const StockSummarySchema = z.object({
  onHand: z.number().int(),
  reserved: z.number().int(),
  available: z.number().int(),
  quarantine: z.number().int(),
  status: z.enum(STOCK_STATUSES),
});

export const VariantSchema = z
  .object({
    id: z.string().uuid(),
    productId: z.string().uuid(),
    name: z.string(),
    attributes: z.record(z.string(), z.string()),
    sku: z.string().nullable(),
    barcode: z.string().nullable(),
    sellingPrice: z.string(),
    currency: z.string(),
    purchaseCost: z.string().optional().openapi({ description: 'Only with costs.read' }),
    avgUnitCost: z.string().optional().openapi({ description: 'Only with costs.read' }),
    lowStockThreshold: z.number().int(),
    isDefault: z.boolean(),
    isArchived: z.boolean(),
    stock: StockSummarySchema,
    version: z.number().int(),
    updatedAt: z.string(),
  })
  .openapi('Variant');

export const ProductSchema = z
  .object({
    id: z.string().uuid(),
    name: z.string(),
    description: z.string().nullable(),
    categoryId: z.string().uuid().nullable(),
    categoryName: z.string().nullable(),
    supplierId: z.string().uuid().nullable(),
    supplierName: z.string().nullable(),
    imageFileId: z.string().uuid().nullable(),
    hasVariants: z.boolean(),
    isArchived: z.boolean(),
    variants: z.array(VariantSchema),
    stock: StockSummarySchema,
    priceRange: z.object({ min: z.string(), max: z.string() }).nullable(),
    version: z.number().int(),
    createdAt: z.string(),
    updatedAt: z.string(),
  })
  .openapi('Product');

export const LookupResultSchema = z.object({ product: ProductSchema, variantId: z.string().uuid() }).openapi('LookupResult');
