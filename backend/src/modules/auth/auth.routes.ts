import { Router } from 'express';
import { applicationDefault, getApps, initializeApp } from 'firebase-admin/app';
import { getAuth, type DecodedIdToken } from 'firebase-admin/auth';
import { z } from 'zod';
import { prisma } from '../../database/prisma.js';

const projectId = 'petcare-mobile-254c2';
const admin = () => getApps().find(a => a.name === 'petcare-auth') ??
  initializeApp({ credential: applicationDefault(), projectId }, 'petcare-auth');
const profileSchema = z.object({ fullName: z.string().trim().min(1).max(160), phone: z.string().trim().max(40).optional() }).strict();
export const authRouter = Router();

authRouter.use(async (req, res, next) => {
  const match = /^Bearer ([^\s]+)$/i.exec(req.headers.authorization ?? '');
  if (!match?.[1]) { res.status(401).json({ error: 'AUTH_REQUIRED' }); return; }
  try {
    const token = await getAuth(admin()).verifyIdToken(match[1], true);
    if (token.email_verified !== true || !token.email) {
      res.status(403).json({ error: 'EMAIL_VERIFICATION_REQUIRED' }); return;
    }
    res.locals.identity = token;
    next();
  } catch (error) {
    const code = (error as { code?: string }).code ?? '';
    if (['auth/id-token-expired','auth/id-token-revoked','auth/argument-error','auth/invalid-id-token','auth/user-disabled','auth/user-not-found'].includes(code)) {
      res.status(401).json({ error: 'INVALID_TOKEN' }); return;
    }
    console.error('Firebase verification failed:', code || 'UNKNOWN');
    res.status(503).json({ error: 'AUTH_SERVICE_UNAVAILABLE' });
  }
});

const accountTypeSchema = z.enum(['PET_OWNER','CLINIC_MANAGER','VETERINARIAN','STORE_MANAGER']);
type AccountType = z.infer<typeof accountTypeSchema>;
type Profile = { requested_account_type: string | null; requested_account_types: string[]; id: string; firebase_uid: string; email: string | null; full_name: string; phone: string | null };
async function ensureAccount(identity: DecodedIdToken, profile?: z.infer<typeof profileSchema>, accountType?: AccountType) {
  return prisma.$transaction(async tx => {
    const rows = await tx.$queryRaw<Profile[]>`
      INSERT INTO petcare.users (firebase_uid,email,full_name)
      VALUES (${identity.uid},${identity.email ?? null},${typeof identity.name === 'string' ? identity.name.trim().slice(0,160) : ''})
      ON CONFLICT (firebase_uid) DO UPDATE SET email=EXCLUDED.email
      RETURNING id,firebase_uid,email,full_name,phone,requested_account_type,requested_account_types
    `;
    const user = rows[0];
    if (!user) throw new Error('Account missing');
    if (accountType) {
      // INSERT ... ON CONFLICT above locks this user's row for the transaction.
      // Preserve all prior selections, including the legacy single selection.
      const types = [...new Set([...user.requested_account_types,
        ...(user.requested_account_type ? [user.requested_account_type] : []), accountType])];
      await tx.$executeRaw`UPDATE petcare.users SET requested_account_type=${accountType}, requested_account_types=ARRAY(SELECT DISTINCT x FROM unnest(requested_account_types || ARRAY[requested_account_type, ${accountType}::text]) AS t(x) WHERE x IS NOT NULL) WHERE id=${user.id}::uuid`;
      user.requested_account_type = accountType;
      user.requested_account_types = types;
    }
    if (user.requested_account_type === 'PET_OWNER' || user.requested_account_types.includes('PET_OWNER')) {
      await tx.$executeRaw`INSERT INTO petcare.user_roles(user_id,role) VALUES (${user.id}::uuid,'PET_OWNER') ON CONFLICT DO NOTHING`;
    }
    if (profile) {
      await tx.$executeRaw`UPDATE petcare.users SET full_name=${profile.fullName}, phone=${profile.phone ?? null} WHERE id=${user.id}::uuid`;
      user.full_name = profile.fullName;
      user.phone = profile.phone ?? null;
    }
    const roles = await tx.$queryRaw<{role: string}[]>`SELECT role FROM petcare.user_roles WHERE user_id=${user.id}::uuid ORDER BY role`;
    return { id:user.id, uid:user.firebase_uid, email:user.email, fullName:user.full_name, phone:user.phone, accountType:user.requested_account_type, accountTypes:[...new Set([...user.requested_account_types, ...(user.requested_account_type ? [user.requested_account_type] : [])])], roles:roles.map(r=>r.role) };
  });
}

authRouter.post('/session', async (_req,res) => {
  try { res.json({ user: await ensureAccount(res.locals.identity as DecodedIdToken) }); }
  catch { console.error('Account sync failed'); res.status(503).json({error:'DATABASE_UNAVAILABLE'}); }
});
authRouter.patch('/profile', async (req,res) => {
  const input = profileSchema.safeParse(req.body);
  if (!input.success) { res.status(400).json({error:'INVALID_PROFILE'}); return; }
  try { res.json({ user: await ensureAccount(res.locals.identity as DecodedIdToken,input.data) }); }
  catch { console.error('Profile sync failed'); res.status(503).json({error:'DATABASE_UNAVAILABLE'}); }
});

authRouter.post('/account-type', async (req,res) => {
  const input = z.object({ accountType: accountTypeSchema }).strict().safeParse(req.body);
  if (!input.success) { res.status(400).json({error:'INVALID_ACCOUNT_TYPE'}); return; }
  try { res.json({ user: await ensureAccount(res.locals.identity as DecodedIdToken, undefined, input.data.accountType) }); }
  catch {
    console.error('Account type save failed'); res.status(503).json({error:'DATABASE_UNAVAILABLE'});
  }
});
