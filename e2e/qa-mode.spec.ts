import { expect, test } from '@playwright/test'
import { createProfile } from './helpers'

// QA mode (qa/README.md): ?qa=1 shows a stable question id; without it a child never sees one.

test('the question id shows only with ?qa=1', async ({ page }) => {
  await createProfile(page)
  await page.goto('/#/play/clock/clock.hands/hands')
  await expect(page.locator('.dot.now')).toHaveCount(1)
  await expect(page.locator('.qa-badge')).toHaveCount(0)

  await page.goto('/#/play/clock/clock.hands/hands?qa=1')
  await page.reload()
  const badge = page.locator('.qa-badge')
  await expect(badge).toBeVisible()
  await expect(badge).toHaveText(/^QA 1\/6 · clock\.hands\/hands#\S+/)
})
