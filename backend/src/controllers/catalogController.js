import * as catalog from '../services/catalogService.js';
import * as products from '../services/productService.js';
import * as inventory from '../services/inventoryService.js';
import * as files from '../services/fileService.js';
import { sendIdempotent } from '../services/idempotencyService.js';
import { requestMeta } from '../middleware/requestId.js';
import { send } from '../utils/respond.js';

/** Runs a create inside the idempotency transaction and answers 201 with the envelope. */
const createIdem = (opType, fn, status = 201) => (req, res) =>
  sendIdempotent(req, res, opType, { params: req.valid.params, body: req.valid.body }, async (tx) => ({
    status,
    body: { data: await fn(tx, req), meta: { requestId: req.id } },
  }));

// ── Categories ──
export const listCategories = async (req, res) => send(res, 200, await catalog.listCategories(req.ctx.businessId));
export const createCategory = createIdem('category.create', (tx, req) => catalog.createCategory(tx, req.ctx, req.auth.userId, req.valid.body));
export const updateCategory = async (req, res) => send(res, 200, await catalog.updateCategory(req.ctx, req.auth.userId, req.valid.params.categoryId, req.valid.body));
export const deleteCategory = async (req, res) => send(res, 200, await catalog.deleteCategory(req.ctx, req.auth.userId, req.valid.params.categoryId, requestMeta(req)));

// ── Suppliers ──
export const listSuppliers = async (req, res) => send(res, 200, await catalog.listSuppliers(req.ctx.businessId, req.valid.query));
export const getSupplier = async (req, res) => send(res, 200, await catalog.getSupplier(req.ctx.businessId, req.valid.params.supplierId));
export const createSupplier = createIdem('supplier.create', (tx, req) => catalog.createSupplier(tx, req.ctx, req.auth.userId, req.valid.body));
export const updateSupplier = async (req, res) => send(res, 200, await catalog.updateSupplier(req.ctx, req.auth.userId, req.valid.params.supplierId, req.valid.body));
export const deleteSupplier = async (req, res) => send(res, 200, await catalog.deleteSupplier(req.ctx, req.auth.userId, req.valid.params.supplierId, requestMeta(req)));

// ── Products ──
export async function listProducts(req, res) {
  const { items, nextCursor } = await products.listProducts(req.ctx, req.valid.query);
  send(res, 200, items, { nextCursor });
}
export const getProduct = async (req, res) => send(res, 200, await products.getProduct(req.ctx, req.valid.params.productId));
export const createProduct = createIdem('product.create', (tx, req) => products.createProduct(tx, req.ctx, req.auth.userId, req.valid.body, requestMeta(req)));
export const updateProduct = async (req, res) => send(res, 200, await products.updateProduct(req.ctx, req.auth.userId, req.valid.params.productId, req.valid.body, requestMeta(req)));
export const archiveProduct = async (req, res) => send(res, 200, await products.setArchived(req.ctx, req.auth.userId, req.valid.params.productId, true, requestMeta(req)));
export const unarchiveProduct = async (req, res) => send(res, 200, await products.setArchived(req.ctx, req.auth.userId, req.valid.params.productId, false, requestMeta(req)));
export const deleteProduct = async (req, res) => send(res, 200, await products.deleteProduct(req.ctx, req.auth.userId, req.valid.params.productId, requestMeta(req)));
export const addVariant = createIdem('variant.create', (tx, req) => products.addVariant(tx, req.ctx, req.auth.userId, req.valid.params.productId, req.valid.body, requestMeta(req)));
export const updateVariant = async (req, res) => send(res, 200, await products.updateVariant(req.ctx, req.auth.userId, req.valid.params.variantId, req.valid.body, requestMeta(req)));
export const deleteVariant = async (req, res) => send(res, 200, await products.deleteVariant(req.ctx, req.auth.userId, req.valid.params.variantId, requestMeta(req)));
export const lookupVariant = async (req, res) => send(res, 200, await products.lookupByCode(req.ctx, req.valid.query.code));

// ── Inventory ──
async function sendPage(res, page) {
  send(res, 200, page.items, { nextCursor: page.nextCursor });
}
export const listInventory = async (req, res) => sendPage(res, await inventory.listInventory(req.ctx, req.valid.query));
export const lowStock = async (req, res) => sendPage(res, await inventory.listInventory(req.ctx, req.valid.query, { lowOnly: true }));
export const listMovements = async (req, res) => sendPage(res, await inventory.listMovements(req.ctx, req.valid.params.variantId, req.valid.query));
export const valuation = async (req, res) => send(res, 200, await inventory.valuation(req.ctx));
export const movementSummary = async (req, res) => send(res, 200, await inventory.movementSummary(req.ctx, req.valid.query));
export const adjustStock = createIdem('stock.adjust', (tx, req) => inventory.adjustStock(tx, req.ctx, req.auth.userId, req.valid.body, requestMeta(req)));
export const createPurchase = createIdem('purchase.create', (tx, req) => inventory.createPurchase(tx, req.ctx, req.auth.userId, req.valid.body, requestMeta(req)));
export const listPurchases = async (req, res) => sendPage(res, await inventory.listPurchases(req.ctx, req.valid.query));
export const getPurchase = async (req, res) => send(res, 200, await inventory.getPurchase(req.ctx, req.valid.params.purchaseId));

// ── Files ──
export const uploadProductImage = async (req, res) => send(res, 201, await files.uploadImage(req.ctx, req.auth.userId, 'PRODUCT_IMAGE', req.body));

export async function downloadFile(req, res) {
  const { file, data } = await files.readFile(req.ctx, req.valid.params.fileId);
  res.set({
    'Content-Type': file.mimeType,
    'Content-Length': String(data.length),
    'Cache-Control': 'private, max-age=31536000, immutable', // file ids never change content
    ETag: `"${file.sha256}"`,
    'X-Content-Type-Options': 'nosniff',
  });
  res.status(200).end(data);
}
