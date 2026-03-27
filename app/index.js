const https = require("https");
const express = require("express");

const app = express();
const prices = [];
let isReady = false;

app.get("/healthz", (req, res) => res.status(200).send("OK"));
app.get("/ready", (req, res) => {
  isReady ? res.status(200).send("Ready") : res.status(503).send("Not Ready");
});

app.listen(3000, () => console.log("Health server running on port 3000"));

function fetchBitcoinPrice() {
  https
    .get("https://api.coinbase.com/v2/prices/BTC-USD/spot", (res) => {
      let data = "";
      res.on("data", (chunk) => (data += chunk));
      res.on("end", () => {
        try {
          const parsed = JSON.parse(data);
          const price = parseFloat(parsed.data.amount);
          prices.push(price);
          isReady = true;
          console.log(`[${new Date().toISOString()}] Bitcoin price: $${price}`);
        } catch (err) {
          console.error("Parse error:", err.message, "Raw response:", data);
        }
      });
    })
    .on("error", (err) => {
      console.error("Error fetching price:", err.message);
    });
}

function calculateAverage() {
  if (prices.length === 0) return;
  const last10 = prices.slice(-10);
  const avg = last10.reduce((a, b) => a + b, 0) / last10.length;
  console.log(
    `[${new Date().toISOString()}] ⭐ 10-min average: $${avg.toFixed(2)}`,
  );
}

setInterval(fetchBitcoinPrice, 60 * 1000);
setInterval(calculateAverage, 10 * 60 * 1000);

fetchBitcoinPrice();
console.log("Bitcoin tracker started...");
