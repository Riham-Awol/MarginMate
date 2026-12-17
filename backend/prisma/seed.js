// Idempotent seed: subscription plans, prices and system expense categories.
// Demo data only when SEED_DEMO=true and not in production.
import 'dotenv/config';
import { pathToFileURL } from 'node:url';
import { DEFAULT_PLANS, SYSTEM_EXPENSE_CATEGORIES } from '../src/config/plans.js';
import { newId } from '../src/utils/ids.js';

/** @param {import('@prisma/client').PrismaClient} prisma */
export async function seedReferenceData(prisma) {
  for (const plan of DEFAULT_PLANS) {
    const { prices, ...fields } = plan;
    const saved = await prisma.subscriptionPlan.upsert({
      where: { code: plan.code },
      // Existing plans keep their (possibly edited) prices and limits; seeds only fill gaps.
      update: {},
      create: { id: newId(), ...fields },
    });
    for (const price of prices) {
      const key = { planId: saved.id, currency: price.currency, interval: 'MONTH', provider: 'MANUAL', region: price.region };
      await prisma.planPrice.upsert({
        where: { planId_currency_interval_provider_region: key },
        update: {},
        create: { id: newId(), ...key, amount: price.amount },
      });
    }
  }
  for (const cat of SYSTEM_EXPENSE_CATEGORIES) {
    const existing = await prisma.expenseCategory.findFirst({ where: { businessId: null, nameKey: cat.nameKey } });
    if (!existing) await prisma.expenseCategory.create({ data: { id: newId(), businessId: null, isSystem: true, ...cat } });
  }
}

async function seedDemo() {
  const { prisma } = await import('../src/db/prisma.js');
  const { register } = await import('../src/services/authService.js');
  const { createBusiness } = await import('../src/services/businessService.js');
  const email = 'demo@marginmate.local';
  let user = await prisma.user.findUnique({ where: { email } });
  if (!user) {
    await register({ fullName: 'Demo Seller', email, password: 'demo-password-123', preferredLocale: 'en', deviceId: 'seed-device-0001' }, {});
    user = await prisma.user.findUniqueOrThrow({ where: { email } });
    await prisma.user.update({ where: { id: user.id }, data: { emailVerifiedAt: new Date() } });
  }
  const owned = await prisma.business.count({ where: { ownerUserId: user.id } });
  if (!owned) await createBusiness(user, { name: 'Hana Boutique (demo)', businessType: 'CLOTHING', countryCode: 'ET' }, {});
  console.log(`Demo login: ${email} / demo-password-123 (development only)`);
}

async function main() {
  const { prisma } = await import('../src/db/prisma.js');
  try {
    await seedReferenceData(prisma);
    console.log('Seeded plans, prices and system expense categories.');
    if (process.env.SEED_DEMO === 'true') {
      if (process.env.NODE_ENV === 'production') throw new Error('Refusing to seed demo data in production.');
      await seedDemo();
    }
  } finally {
    await prisma.$disconnect();
  }
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  main().catch((err) => {
    console.error(err);
    process.exit(1);
  });
}
