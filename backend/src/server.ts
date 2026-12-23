import "dotenv/config";
import { app } from "./app.js";

const port = Number(process.env.PORT ?? 3000);

app.listen(port, "127.0.0.1", () => {
  console.log("==============================");
  console.log("PetCare Backend is running");
  console.log(`http://127.0.0.1:${port}`);
  console.log("==============================");
});
