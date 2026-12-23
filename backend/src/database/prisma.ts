import "dotenv/config";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../generated/prisma/client.js";

const connectionString = process.env.DATABASE_URL;

if (!connectionString) {
  throw new Error("DATABASE_URL is missing");
}

const url = new URL(connectionString);

for (const key of [
  "sslmode",
  "sslrootcert",
  "sslcert",
  "sslkey",
  "ssl",
  "uselibpqcompat"
]) {
  url.searchParams.delete(key);
}

const certificate = readFileSync(
  resolve(process.cwd(), "certs", "supabase-ca.crt"),
  "utf8"
);

const adapter = new PrismaPg(
  {
    connectionString: url.toString(),
    max: 5,
    connectionTimeoutMillis: 10000,
    ssl: {
      ca: certificate,
      rejectUnauthorized: true,
    },
  },
  { schema: "petcare" }
);

export const prisma = new PrismaClient({ adapter });