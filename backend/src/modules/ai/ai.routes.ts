import { Router } from 'express';
import multer from 'multer';
import { rateLimit } from 'express-rate-limit';
import { applicationDefault, getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';

export const aiRouter = Router();

const admin = () =>
  getApps().find(a => a.name === 'petcare-auth') ??
  initializeApp({
    credential: applicationDefault(),
    projectId: 'petcare-mobile-254c2'
  }, 'petcare-auth');

const upload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 8 * 1024 * 1024,
    files: 1,
    fields: 0
  }
});

aiRouter.use(rateLimit({
  windowMs: 60_000,
  limit: 10,
  standardHeaders: true,
  legacyHeaders: false
}));

aiRouter.use(async (req, res, next) => {
  const match = /^Bearer ([^\s]+)$/i.exec(
    req.headers.authorization ?? ''
  );

  if (!match?.[1]) {
    res.status(401).json({ error: 'AUTH_REQUIRED' });
    return;
  }

  try {
    const identity = await getAuth(admin())
      .verifyIdToken(match[1], true);

    if (!identity.email_verified || !identity.email) {
      res.status(403).json({
        error: 'EMAIL_VERIFICATION_REQUIRED'
      });
      return;
    }

    res.locals.identity = identity;
    next();
  } catch {
    res.status(401).json({ error: 'INVALID_TOKEN' });
  }
});

aiRouter.post('/predict/:species', (req, res, next) => {
  const species = String(req.params.species).toLowerCase();

  if (species !== 'dog' && species !== 'cat') {
    res.status(400).json({ error: 'UNSUPPORTED_SPECIES' });
    return;
  }

  next();
}, (req, res, next) => {
  upload.single('file')(req, res, error => {
    if (error) {
      res.status(error.code === 'LIMIT_FILE_SIZE' ? 413 : 400)
        .json({ error: 'INVALID_UPLOAD' });
      return;
    }
    next();
  });
}, async (req, res) => {
  const species = String(req.params.species).toLowerCase();

  if (!req.file || !req.file.size) {
    res.status(400).json({ error: 'IMAGE_REQUIRED' });
    return;
  }

  if (!['image/jpeg', 'image/png', 'image/webp']
      .includes(req.file.mimetype)) {
    res.status(415).json({ error: 'INVALID_IMAGE_TYPE' });
    return;
  }

  try {
    const form = new FormData();

    form.append(
      'file',
      new Blob([new Uint8Array(req.file.buffer)], {
        type: req.file.mimetype
      }),
      'scan-image'
    );

    const response = await fetch(
      `http://127.0.0.1:8000/predict/${species}`,
      {
        method: 'POST',
        body: form,
        redirect: 'error',
        signal: AbortSignal.timeout(60000)
      }
    );

    if (!response.ok) {
      res.status(response.status === 422 ? 422 : 502)
        .json({ error: 'AI_ANALYSIS_FAILED' });
      return;
    }

    res.json(await response.json());
  } catch {
    res.status(503).json({
      error: 'AI_SERVICE_UNAVAILABLE'
    });
  }
});
