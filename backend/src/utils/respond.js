/** Sends the standard success envelope `{ data, meta }`. */
export function send(res, status, data, meta = {}) {
  return res.status(status).json({ data, meta: { requestId: res.req.id, ...meta } });
}
