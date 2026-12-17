/**
 * Application error with a stable machine-readable `code`.
 * The mobile app localizes messages by code; `message` is an English fallback.
 */
export class AppError extends Error {
  /**
   * @param {number} status HTTP status
   * @param {string} code   stable error code, e.g. INSUFFICIENT_STOCK
   * @param {string} message English, user-safe message
   * @param {unknown} [details]
   */
  constructor(status, code, message, details) {
    super(message);
    this.name = 'AppError';
    this.status = status;
    this.code = code;
    this.details = details;
  }
}

export const badRequest = (code, message, details) => new AppError(400, code, message, details);
export const validationError = (details) => new AppError(400, 'VALIDATION_ERROR', 'Some fields are invalid.', details);
export const unauthenticated = (code = 'UNAUTHENTICATED', message = 'Please sign in again.') => new AppError(401, code, message);
export const forbidden = (message = 'You do not have permission to do this.') => new AppError(403, 'FORBIDDEN', message);
export const notFound = (what = 'Resource') => new AppError(404, 'NOT_FOUND', `${what} not found.`);
export const conflict = (code, message, details) => new AppError(409, code, message, details);
export const versionConflict = (current) =>
  new AppError(409, 'VERSION_CONFLICT', 'This record was changed elsewhere. Reload and try again.', { currentVersion: current });
export const ruleViolation = (message, details) => new AppError(422, 'BUSINESS_RULE_VIOLATION', message, details);
export const planLimit = (limit, details) =>
  new AppError(403, 'PLAN_LIMIT_REACHED', `Your plan allows ${limit}. Upgrade to add more.`, details);
export const featureNotInPlan = (feature, requiredPlan) =>
  new AppError(403, 'FEATURE_NOT_IN_PLAN', 'This feature is not included in your plan.', { feature, requiredPlan });
