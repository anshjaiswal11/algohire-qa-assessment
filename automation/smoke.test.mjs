import assert from 'node:assert/strict';
import test from 'node:test';
import { chromium } from 'playwright';

const baseURL = process.env.WEBSITE_BASE_URL ?? 'https://automationintesting.online';

async function openPage(run) {
  const browser = await chromium.launch();
  try {
    const page = await browser.newPage({
      viewport: { width: 1440, height: 900 },
      timezoneId: 'Asia/Kolkata',
      locale: 'en-GB',
    });
    await run(page);
  } finally {
    await browser.close();
  }
}

async function firstRoom(page) {
  await page.goto(baseURL);
  const card = page.locator('.card').filter({
    has: page.getByRole('link', { name: 'Book now', exact: true }),
  }).first();
  await card.waitFor({ state: 'visible' });
  return card;
}

function addDays(isoDate, nights) {
  const date = new Date(isoDate + 'T00:00:00Z');
  date.setUTCDate(date.getUTCDate() + nights);
  return date.toISOString().slice(0, 10);
}

function moneyToPence(text) {
  const match = text.match(/£([\d,]+)(?:\.(\d{2}))?/);
  assert.ok(match, 'Expected a visible GBP amount in ' + JSON.stringify(text));
  return Number(match[1].replaceAll(',', '')) * 100 + Number(match[2] ?? 0);
}

test('UI-01 public card and reservation show the same room type and rate', async () => {
  await openPage(async page => {
    const card = await firstRoom(page);
    const type = (await card.getByRole('heading').innerText()).trim();
    const cardPrice = moneyToPence(await card.innerText());
    const booking = card.getByRole('link', { name: 'Book now', exact: true });
    const target = new URL(await booking.getAttribute('href'), baseURL);
    await booking.click();
    await page.waitForURL(url => url.pathname === target.pathname);
    await page.getByRole('heading', { name: type + ' Room', exact: true }).last().waitFor();
    const box = page.getByRole('heading', { name: 'Book This Room', exact: true }).locator('..');
    assert.equal(moneyToPence(await box.innerText()), cardPrice);
  });
});

test('FUN-02 a two-night quote reconciles to the displayed nightly rate and fees', async () => {
  await openPage(async page => {
    const card = await firstRoom(page);
    const href = await card.getByRole('link', { name: 'Book now', exact: true }).getAttribute('href');
    const detail = new URL(href, baseURL);
    const checkin = detail.searchParams.get('checkin');
    assert.match(checkin ?? '', /^\d{4}-\d{2}-\d{2}$/);
    detail.searchParams.set('checkout', addDays(checkin, 2));
    await page.goto(detail.href);
    const summary = page.getByRole('heading', { name: 'Price Summary', exact: true }).locator('..');
    await summary.waitFor();
    const line = name => summary.getByText(name, { exact: true }).locator('..').innerText();
    const nightLabel = summary.getByText(/£[\d,.]+ x 2 nights/);
    const rate = moneyToPence(await nightLabel.innerText());
    const nightsRow = await nightLabel.locator('..').innerText();
    const quotedAmounts = [...nightsRow.matchAll(/£[\d,.]+/g)].map(([value]) => moneyToPence(value));
    assert.equal(quotedAmounts.at(-1), rate * 2);
    const fees = moneyToPence(await line('Cleaning fee')) + moneyToPence(await line('Service fee'));
    assert.equal(moneyToPence(await line('Total')), rate * 2 + fees);
  });
});

test('FUN-05 successful admin sign-in opens room management', {
  skip: !process.env.RBP_USERNAME || !process.env.RBP_PASSWORD
    ? 'Set RBP_USERNAME and RBP_PASSWORD for the admin smoke case.'
    : false,
}, async () => {
  await openPage(async page => {
    await page.goto(baseURL + '/admin');
    await page.getByLabel('Username', { exact: true }).fill(process.env.RBP_USERNAME);
    await page.getByLabel('Password', { exact: true }).fill(process.env.RBP_PASSWORD);
    await page.getByRole('button', { name: 'Login', exact: true }).click();
    await page.waitForURL('**/admin/rooms');
    await page.getByTestId('roomName').waitFor({ state: 'visible' });
    assert.equal(await page.getByRole('link', { name: /^Messages\b/ }).count(), 1);
  });
});