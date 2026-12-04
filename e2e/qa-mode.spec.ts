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

// The report button needs a build with the script URL (D31). CI sets VITE_QA_REPORT_URL from a repository variable; locally:
// VITE_QA_REPORT_URL=https://qa-report.test/exec npm run e2e (use a fresh build, not a reused server).
const reportUrl = process.env.VITE_QA_REPORT_URL

test.describe('report a problem', () => {
  test.skip(!reportUrl, 'this build has no report URL')

  test('exists only in QA mode, and sends the agreed fields', async ({ page }) => {
    const posts: { body: string; type: string }[] = []
    await page.route(reportUrl!, route => {
      posts.push({ body: route.request().postData() ?? '', type: route.request().headers()['content-type'] ?? '' })
      return route.fulfill({ status: 200, body: 'ok' })
    })
    await createProfile(page)
    await page.goto('/#/play/clock/clock.hands/hands')
    await expect(page.locator('.dot.now')).toHaveCount(1)
    await expect(page.locator('.qa-report-open')).toHaveCount(0)

    await page.goto('/#/play/clock/clock.hands/hands?qa=1')
    await page.reload()
    await page.locator('.qa-report-open').click()
    await expect(page.locator('.qa-report-send')).toBeDisabled()
    await page.locator('.qa-report-text').fill('both hands look the same length')
    // Typing must not answer the game: no dot moved on.
    await expect(page.locator('.dot.done')).toHaveCount(0)
    await page.locator('.qa-report-send').click()
    await expect(page.locator('.qa-report-status')).toHaveText('Sent')

    expect(posts).toHaveLength(1)
    expect(posts[0]!.type).toContain('text/plain')
    const report = JSON.parse(posts[0]!.body)
    expect(Object.keys(report).sort()).toEqual(['app_version', 'device', 'key', 'question_id', 'screen', 'text', 'token'])
    expect(report.key).toBe('clock.hands/hands')
    expect(report.question_id).toMatch(/^clock\.hands\/hands#\S+/)
    expect(report.text).toBe('both hands look the same length')
    expect(report.screen).toMatch(/^\d+x\d+ @\d/)
  })

  test('a failed send keeps the text', async ({ page }) => {
    await page.route(reportUrl!, route => route.abort())
    await createProfile(page)
    await page.goto('/#/play/clock/clock.hands/hands?qa=1')
    await page.reload()
    await page.locator('.qa-report-open').click()
    await page.locator('.qa-report-text').fill('keep me')
    await page.locator('.qa-report-send').click()
    await expect(page.getByRole('alert')).toContainText('Not sent')
    await expect(page.locator('.qa-report-text')).toHaveValue('keep me')
  })
})
