import nodemailer from 'nodemailer';
import { env } from '../config/env.js';
import { logger } from '../config/logger.js';

// Amharic copy must be reviewed by a native speaker before release (docs/RISKS.md D4).
const TEMPLATES = {
  verifyEmail: {
    en: (p) => ({
      subject: `${p.code} is your MarginMate verification code`,
      text: `Hello ${p.name},\n\nYour MarginMate verification code is:\n\n    ${p.code}\n\nEnter it in the app. The code expires in 24 hours.`,
    }),
    am: (p) => ({
      subject: `የMarginMate ማረጋገጫ ኮድዎ ${p.code} ነው`,
      text: `ሰላም ${p.name}፣\n\nየMarginMate ማረጋገጫ ኮድዎ፦\n\n    ${p.code}\n\nኮዱን በመተግበሪያው ውስጥ ያስገቡ። ኮዱ ከ24 ሰዓት በኋላ አያገለግልም።`,
    }),
  },
  passwordReset: {
    en: (p) => ({
      subject: `${p.code} is your MarginMate password reset code`,
      text: `Hello ${p.name},\n\nYour password reset code is:\n\n    ${p.code}\n\nEnter it in the app to choose a new password. The code expires in 15 minutes. If you did not ask for this, ignore this email — your password stays the same.`,
    }),
    am: (p) => ({
      subject: `የMarginMate የይለፍ ቃል መቀየሪያ ኮድዎ ${p.code} ነው`,
      text: `ሰላም ${p.name}፣\n\nየይለፍ ቃል መቀየሪያ ኮድዎ፦\n\n    ${p.code}\n\nአዲስ የይለፍ ቃል ለማስገባት ኮዱን በመተግበሪያው ውስጥ ያስገቡ። ኮዱ ከ15 ደቂቃ በኋላ አያገለግልም። ይህን ካልጠየቁ ኢሜይሉን ችላ ይበሉ — የይለፍ ቃልዎ አይቀየርም።`,
    }),
  },
  staffInvite: {
    en: (p) => ({
      subject: `You're invited to join ${p.businessName} on MarginMate`,
      text: `${p.inviterName} invited you to join ${p.businessName} as ${p.role}.\n\nInstall MarginMate and sign in (or create an account) with this email address. The invitation appears in the app. It expires in 7 days.`,
    }),
    am: (p) => ({
      subject: `${p.businessName}ን በMarginMate እንዲቀላቀሉ ተጋብዘዋል`,
      text: `${p.inviterName} ${p.businessName}ን እንደ ${p.role} እንዲቀላቀሉ ጋብዞዎታል።\n\nMarginMateን ጭነው በዚህ ኢሜይል አድራሻ ይግቡ (ወይም መለያ ይክፈቱ)። ግብዣው በመተግበሪያው ውስጥ ይታያል። ግብዣው ከ7 ቀን በኋላ አያገለግልም።`,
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
