import { aiRouter } from "./modules/ai/ai.routes.js";
import { authRouter } from "./modules/auth/auth.routes.js";
import express from "express";
import cors from "cors";
import helmet from "helmet";
import { rateLimit } from "express-rate-limit";

export const app = express();

app.disable("x-powered-by");

app.use(helmet());
app.use(cors({ origin: false }));
app.use(express.json({ limit: "1mb" }));

app.use(rateLimit({
  windowMs: 60 * 1000,
  limit: 120,
  standardHeaders: true,
  legacyHeaders: false
}));

app.get("/api/v1/health", (_req, res) => {
  res.status(200).json({
    success: true,
    service: "PetCare API",
    version: "1.0.0",
    status: "online",
    timestamp: new Date().toISOString()
  });
});

app.use("/api/v1/auth", authRouter);
app.use("/api/v1/ai", aiRouter);

app.use((_req, res) => {
  res.status(404).json({
    success: false,
    error: "ROUTE_NOT_FOUND"
  });
});


