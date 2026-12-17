import nodemailer from 'nodemailer';
import { env } from '../config/env.js';
import { logger } from '../config/logger.js';

// Amharic copy must be reviewed by a native speaker before release (docs/RISKS.md D4).
const TEMPLATES = {
  verifyEmail: {
    en: (p) => ({
      subject: 'Confirm your MarginMate email',
      text: `Hello ${p.name},\n\nConfirm your email address by opening this link:\n${p.link}\n\nThe link expires in 48 hours.`,
    }),
    am: (p) => ({
      subject: 'የMarginMate ኢሜይልዎን ያረጋግጡ',
      text: `ሰላም ${p.name}፣\n\nየኢሜይል አድራሻዎን ለማረጋገጥ ይህን ሊንክ ይክፈቱ፦\n${p.link}\n\nሊንኩ ከ48 ሰዓት በኋላ አያገለግልም።`,
    }),
  },
  passwordReset: {
    en: (p) => ({
      subject: 'Reset your MarginMate password',
      text: `Hello ${p.name},\n\nOpen this link to choose a new password:\n${p.link}\n\nThe link expires in 1 hour. If you did not ask for this, ignore this email — your password stays the same.`,
    }),
    am: (p) => ({
      subject: 'የMarginMate የይለፍ ቃልዎን ይቀይሩ',
      text: `ሰላም ${p.name}፣\n\nአዲስ የይለፍ ቃል ለማስገባት ይህን ሊንክ ይክፈቱ፦\n${p.link}\n\nሊንኩ ከ1 ሰዓት በኋላ አያገለግልም። ይህን ካልጠየቁ ኢሜይሉን ችላ ይበሉ — የይለፍ ቃልዎ አይቀየርም።`,
    }),
  },
  staffInvite: {
    en: (p) => ({
      subject: `You're invited to join ${p.businessName} on MarginMate`,
      text: `${p.inviterName} invited you to join ${p.businessName} as ${p.role}.\n\nInstall MarginMate, sign in with this email address, then open:\n${p.link}\n\nThe invitation expires in 7 days.`,
    }),
    am: (p) => ({
      subject: `${p.businessName}ን በMarginMate እንዲቀላቀሉ ተጋብዘዋል`,
      text: `${p.inviterName} ${p.businessName}ን እንደ ${p.role} እንዲቀላቀሉ ጋብዞዎታል።\n\nMarginMateን ጭነው በዚህ ኢሜይል ይግቡ፣ ከዚያ ይህን ይክፈቱ፦\n${p.link}\n\nግብዣው ከ7 ቀን በኋላ አያገለግልም።`,
    }),
  },
};

/** Emails captured by the `memory` transport (tests only). */
export const memoryOutbox = [];

let smtp;
function smtpTransport() {
  smtp ??= nodemailer.createTransport({
    host: env.SMTP_HOST,
    port: env.SMTP_PORT ?? (env.SMTP_SECURE ? 465 : 587),
    secure: env.SMTP_SECURE,
    auth: env.SMTP_USER ? { user: env.SMTP_USER, pass: env.SMTP_PASS } : undefined,
  });
  return smtp;
}

/**
 * Sends a templated email. Failures are logged, never thrown: an email outage must not
 * break registration (the user can request the email again).
 * @param {{ to: string, template: keyof typeof TEMPLATES, locale?: string, params: object }} msg
 */
export async function sendEmail({ to, template, locale = 'en', params }) {
  const byLocale = TEMPLATES[template];
  const render = byLocale[locale] ?? byLocale.en;
  const { subject, text } = render(params);
  try {
    switch (env.EMAIL_TRANSPORT) {
      case 'memory':
        memoryOutbox.push({ to, template, subject, text, params });
        break;
      case 'smtp':
        await smtpTransport().sendMail({ from: env.EMAIL_FROM, to, subject, text });
        break;
      default:
        logger.info({ to, subject }, `[email:console]\n${text}`);
    }
    return true;
  } catch (err) {
    logger.error({ err, template }, 'Email delivery failed');
    return false;
  }
}

/** Builds a link the mobile app opens (Android App Link / deep link configured in Phase 3). */
export const appLink = (path, token) => `${env.appLinkBaseUrl.replace(/\/$/, '')}${path}?token=${encodeURIComponent(token)}`;
