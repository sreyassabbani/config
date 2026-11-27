// The headless browser for ui-proof's generic scripts: UI_PROOF_BROWSER, else the
// first installed Chromium, else Playwright's own (npx playwright-core install chromium).
const fs = require('fs');
const { chromium } = require('playwright-core');
const executablePath = [process.env.UI_PROOF_BROWSER, '/Applications/Helium.app/Contents/MacOS/Helium',
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '/Applications/Chromium.app/Contents/MacOS/Chromium',
  '/usr/bin/chromium', '/usr/bin/google-chrome'].find((p) => p && fs.existsSync(p));
module.exports = { chromium, launch: () => chromium.launch({ headless: true, ...(executablePath ? { executablePath } : {}) }) };
