import { Router } from 'express';
import { z } from '../../openapi/registry.js';
import { uuid } from '../../openapi/common.js';
import * as c from '../../controllers/catalogController.js';
import * as v from '../../validators/catalogValidators.js';
import * as iv from '../../validators/inventoryValidators.js';
import { env } from '../../config/env.js';
import { defineRoute } from '../define.js';

export const catalogRouter = Router();
const r = (spec) => defineRoute(catalogRouter, spec);
const B = '/businesses/:businessId';
const READ = ['products.read'];
const WRITE = ['products.write'];

// Categories
let tags = ['Categories'];
r({ tags, method: 'get', path: `${B}/categories`, summary: 'List categories (with active product counts)', business: true, permissions: READ, request: { params: v.businessParams }, response: { data: z.array(v.CategorySchema) }, handler: c.listCategories });
r({ tags, method: 'post', path: `${B}/categories`, summary: 'Create a category', business: true, permissions: WRITE, idempotent: true, request: { params: v.businessParams, body: v.createCategoryBody }, response: { status: 201, data: v.CategorySchema }, errors: [409], handler: c.createCategory });
r({ tags, method: 'patch', path: `${B}/categories/:categoryId`, summary: 'Rename or reorder a category', business: true, permissions: WRITE, request: { params: v.categoryParams, body: v.updateCategoryBody }, response: { data: v.CategorySchema }, errors: [409], handler: c.updateCategory });
r({ tags, method: 'delete', path: `${B}/categories/:categoryId`, summary: 'Delete a category (its products become uncategorised)', business: true, permissions: WRITE, request: { params: v.categoryParams }, response: { data: z.object({ id: uuid, productsUncategorised: z.number().int() }) }, handler: c.deleteCategory });

// Suppliers
tags = ['Suppliers'];
r({ tags, method: 'get', path: `${B}/suppliers`, summary: 'List suppliers', business: true, permissions: READ, request: { params: v.businessParams, query: v.listSuppliersQuery }, response: { data: z.array(v.SupplierSchema) }, handler: c.listSuppliers });
r({ tags, method: 'post', path: `${B}/suppliers`, summary: 'Add a supplier', business: true, permissions: WRITE, idempotent: true, request: { params: v.businessParams, body: v.createSupplierBody }, response: { status: 201, data: v.SupplierSchema }, errors: [409], handler: c.createSupplier });
r({ tags, method: 'get', path: `${B}/suppliers/:supplierId`, summary: 'Get a supplier', business: true, permissions: READ, request: { params: v.supplierParams }, response: { data: v.SupplierSchema }, handler: c.getSupplier });
r({ tags, method: 'patch', path: `${B}/suppliers/:supplierId`, summary: 'Update a supplier', business: true, permissions: WRITE, request: { params: v.supplierParams, body: v.updateSupplierBody }, response: { data: v.SupplierSchema }, errors: [409], handler: c.updateSupplier });
r({ tags, method: 'delete', path: `${B}/suppliers/:supplierId`, summary: 'Delete a supplier (past purchases keep their record)', business: true, permissions: WRITE, request: { params: v.supplierParams }, response: { data: z.object({ id: uuid }) }, handler: c.deleteSupplier });

// Products & variants
tags = ['Products'];
r({ tags, method: 'get', path: `${B}/products`, summary: 'List products with stock status', business: true, permissions: READ, request: { params: v.businessParams, query: v.listProductsQuery }, response: { data: z.array(v.ProductSchema) }, handler: c.listProducts });
r({ tags, method: 'post', path: `${B}/products`, summary: 'Create a product (with variants and opening stock)', description: 'Checks the active-product limit and the `variants` feature (more than one variant).', business: true, permissions: WRITE, idempotent: true, request: { params: v.businessParams, body: v.createProductBody }, response: { status: 201, data: v.ProductSchema }, errors: [409], handler: c.createProduct });
r({ tags, method: 'get', path: `${B}/products/:productId`, summary: 'Get a product with variants and stock', business: true, permissions: READ, request: { params: v.productParams }, response: { data: v.ProductSchema }, handler: c.getProduct });
r({ tags, method: 'patch', path: `${B}/products/:productId`, summary: 'Update product details (version-checked)', business: true, permissions: WRITE, request: { params: v.productParams, body: v.updateProductBody }, response: { data: v.ProductSchema }, errors: [409], handler: c.updateProduct });
r({ tags, method: 'post', path: `${B}/products/:productId/archive`, summary: 'Archive (hide; frees a plan slot; history kept)', business: true, permissions: WRITE, request: { params: v.productParams }, response: { data: v.ProductSchema }, handler: c.archiveProduct });
r({ tags, method: 'post', path: `${B}/products/:productId/unarchive`, summary: 'Unarchive (re-checks the product limit)', business: true, permissions: WRITE, request: { params: v.productParams }, response: { data: v.ProductSchema }, handler: c.unarchiveProduct });
r({ tags, method: 'delete', path: `${B}/products/:productId`, summary: 'Delete a product entered by mistake', description: '409 HAS_HISTORY when it has sales, purchases or stock changes — archive instead.', business: true, permissions: WRITE, request: { params: v.productParams }, response: { data: z.object({ id: uuid }) }, errors: [409], handler: c.deleteProduct });
r({ tags, method: 'post', path: `${B}/products/:productId/variants`, summary: 'Add a variant (plan feature: variants)', business: true, permissions: WRITE, idempotent: true, request: { params: v.productParams, body: v.newVariantBody }, response: { status: 201, data: v.ProductSchema }, errors: [409, 422], handler: c.addVariant });
r({ tags, method: 'get', path: `${B}/variants/lookup`, summary: 'Find a product by barcode or SKU', business: true, permissions: READ, request: { params: v.businessParams, query: v.lookupQuery }, response: { data: v.LookupResultSchema }, handler: c.lookupVariant });
r({ tags, method: 'patch', path: `${B}/variants/:variantId`, summary: 'Update a variant: price, cost, codes, threshold, archive', business: true, permissions: WRITE, request: { params: v.variantParams, body: v.updateVariantBody }, response: { data: v.ProductSchema }, errors: [409, 422], handler: c.updateVariant });
r({ tags, method: 'delete', path: `${B}/variants/:variantId`, summary: 'Delete a variant without history', business: true, permissions: WRITE, request: { params: v.variantParams }, response: { data: v.ProductSchema }, errors: [409, 422], handler: c.deleteVariant });

// Inventory
tags = ['Inventory'];
r({ tags, method: 'get', path: `${B}/inventory`, summary: 'Stock per variant (value with costs.read)', business: true, permissions: READ, request: { params: v.businessParams, query: iv.inventoryQuery }, response: { data: z.array(iv.InventoryRowSchema) }, handler: c.listInventory });
r({ tags, method: 'get', path: `${B}/inventory/low-stock`, summary: 'Variants that are low or out of stock (lowest first)', business: true, permissions: READ, request: { params: v.businessParams, query: iv.inventoryQuery }, response: { data: z.array(iv.InventoryRowSchema) }, handler: c.lowStock });
r({ tags, method: 'get', path: `${B}/inventory/valuation`, summary: 'Inventory value at average cost', business: true, permissions: ['costs.read'], request: { params: v.businessParams }, response: { data: iv.ValuationSchema }, handler: c.valuation });
r({ tags, method: 'get', path: `${B}/inventory/movement-summary`, summary: 'Units added and removed per day (oldest first, quiet days included)', business: true, permissions: READ, request: { params: v.businessParams, query: iv.movementSummaryQuery }, response: { data: iv.MovementSummarySchema }, handler: c.movementSummary });
r({ tags, method: 'post', path: `${B}/inventory/adjustments`, summary: 'Correct stock (damaged, lost, found, count)', business: true, permissions: ['inventory.adjust'], idempotent: true, request: { params: v.businessParams, body: iv.adjustmentBody }, response: { status: 201, data: iv.AdjustmentResultSchema }, errors: [422], handler: c.adjustStock });
r({ tags, method: 'get', path: `${B}/variants/:variantId/movements`, summary: 'Stock history of a variant (newest first)', business: true, permissions: READ, request: { params: v.variantParams, query: iv.movementsQuery }, response: { data: z.array(iv.MovementSchema) }, handler: c.listMovements });

// Purchases
tags = ['Purchases'];
r({ tags, method: 'post', path: `${B}/purchases`, summary: 'Record a stock purchase (stock in, average cost, optional payment)', business: true, permissions: ['inventory.adjust', 'costs.read'], idempotent: true, request: { params: v.businessParams, body: iv.purchaseBody }, response: { status: 201, data: iv.PurchaseSchema }, errors: [422], handler: c.createPurchase });
r({ tags, method: 'get', path: `${B}/purchases`, summary: 'List purchases', business: true, permissions: ['costs.read'], request: { params: v.businessParams, query: iv.listPurchasesQuery }, response: { data: z.array(iv.PurchaseSchema) }, handler: c.listPurchases });
r({ tags, method: 'get', path: `${B}/purchases/:purchaseId`, summary: 'Get a purchase', business: true, permissions: ['costs.read'], request: { params: iv.purchaseParams }, response: { data: iv.PurchaseSchema }, handler: c.getPurchase });

// Files
tags = ['Files'];
const FileSchema = z.object({ id: uuid, purpose: z.string(), mimeType: z.string(), sizeBytes: z.number().int(), createdAt: z.string() }).openapi('File');
r({ tags, method: 'post', path: `${B}/files/product-images`, summary: 'Upload a product image (JPEG, PNG or WebP bytes as the body)', business: true, permissions: WRITE, raw: { types: ['image/jpeg', 'image/png', 'image/webp'], maxBytes: env.UPLOAD_MAX_BYTES }, request: { params: v.businessParams }, response: { status: 201, data: FileSchema }, handler: c.uploadProductImage });
r({ tags, method: 'get', path: `${B}/files/:fileId`, summary: 'Download a file (image bytes)', business: true, permissions: READ, request: { params: z.object({ businessId: uuid, fileId: uuid }) }, response: { description: 'The file bytes' }, handler: c.downloadFile });
