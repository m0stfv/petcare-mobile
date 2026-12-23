import { prisma } from "../src/database/prisma.js";

async function main() {
  try {
    await prisma.$connect();

    console.log("DATABASE CONNECTION: SUCCESS");

    const tables = await prisma.$queryRaw`
      SELECT COUNT(*)::int AS total
      FROM information_schema.tables
      WHERE table_schema = 'petcare'
        AND table_type = 'BASE TABLE'
    `;

    console.log("DATABASE TABLES:", tables);

    console.log("USERS:", await prisma.users.count());
    console.log("PETS:", await prisma.pets.count());
    console.log("CLINICS:", await prisma.clinics.count());
    console.log("APPOINTMENTS:", await prisma.appointments.count());

    console.log("ALL DATABASE CHECKS PASSED");
  } catch (error) {
    console.error(error);
    process.exitCode = 1;
  } finally {
    await prisma.$disconnect();
  }
}

main();