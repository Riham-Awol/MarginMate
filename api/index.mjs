// The backend as a Vercel Function (docs/DEPLOYMENT.md). Settings that follow from running on Vercel
// are filled in here, so only the database and the two secrets are configured in the dashboard.
process.env.NODE_ENV ??= 'production';
process.env.TRUST_PROXY ??= '1'; // Vercel's proxy sets the client address.
process.env.STORAGE_DRIVER ??= 'database'; // A function's disk is not permanent.
process.env.UPLOAD_MAX_BYTES ??= String(4 * 1024 * 1024); // Vercel refuses request bodies over 4.5 MB.

const { createApp } = await import('../backend/src/app.js');

export default createApp();
