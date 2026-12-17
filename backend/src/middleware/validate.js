import { validationError } from '../utils/errors.js';

const formatIssues = (issues, location) =>
  issues.map((i) => ({ location, path: i.path.join('.'), code: i.code, message: i.message }));

/**
 * Validates params, query and body with Zod schemas and stores the parsed values in `req.valid`.
 * Unknown body keys are rejected when the schema is strict.
 */
export function validate({ params, query, body, headers } = {}) {
  return (req, _res, next) => {
    const issues = [];
    const valid = {};
    for (const [location, schema, source] of [
      ['params', params, req.params],
      ['query', query, req.query],
      ['body', body, req.body ?? {}],
      ['headers', headers, req.headers],
    ]) {
      if (!schema) continue;
      const parsed = schema.safeParse(source);
      if (parsed.success) valid[location] = parsed.data;
      else issues.push(...formatIssues(parsed.error.issues, location));
    }
    if (issues.length) return next(validationError(issues));
    req.valid = valid;
    return next();
  };
}
