import { describe, expect, it, vi } from 'vitest'
import scriptSource from '../../qa/apps-script/Code.gs?raw'
import { QA_REPORT_MAX, buildQaReport, describeDevice, qaReportEnabled, sendQaReport, type QaReportConfig } from './qa'

const config: QaReportConfig = { url: 'https://script.example/exec', token: 'tok', version: 'abc123' }
const input = {
  gameKey: 'clock.half/read', questionId: 'clock.half/read#h:3:30', text: '  hands overlap  ',
  userAgent: 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
  touch: false, width: 390, height: 844, ratio: 3,
}

describe('report payload', () => {
  it('has exactly the agreed fields and no profile data', () => {
    const r = buildQaReport(input, config)
    expect(r).toEqual({
      token: 'tok', key: 'clock.half/read', question_id: 'clock.half/read#h:3:30', text: 'hands overlap',
      device: 'Chrome 131, macOS, mouse', screen: '390x844 @3', app_version: 'abc123',
    })
  })
  it('cuts text at the limit', () => {
    expect(buildQaReport({ ...input, text: 'x'.repeat(900) }, config).text).toHaveLength(QA_REPORT_MAX)
  })
  it('names common devices', () => {
    expect(describeDevice('Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1', true)).toBe('Safari 17, iOS, touch')
    expect(describeDevice('Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36', true)).toBe('Chrome 120, Android, touch')
  })
})

describe('when the report exists (D31)', () => {
  it('needs both QA mode and the build URL', () => {
    expect(qaReportEnabled(config, true)).toBe(true)
    expect(qaReportEnabled(config, false)).toBe(false)
    expect(qaReportEnabled({ ...config, url: '' }, true)).toBe(false)
  })
  it('posts text/plain no-cors to the script URL, and reports failure', async () => {
    const post = vi.fn().mockResolvedValue(new Response())
    expect(await sendQaReport(config, buildQaReport(input, config), post)).toBe(true)
    const [url, init] = post.mock.calls[0]!
    expect(url).toBe(config.url)
    expect(init).toMatchObject({ method: 'POST', mode: 'no-cors', headers: { 'Content-Type': 'text/plain' } })
    expect(await sendQaReport(config, buildQaReport(input, config), vi.fn().mockRejectedValue(new Error('offline')))).toBe(false)
  })
})

// The Apps Script file is plain JavaScript; load it here and test its checks.
const script = new Function(`${scriptSource}; return { validateReport, sanitizeCell }`)() as {
  validateReport: (r: unknown, token: string, keys: string[]) => string
  sanitizeCell: (v: string) => string
}
const KEYS = ['clock.half/read', 'clock.half/set']
const good = () => buildQaReport(input, config)

describe('Apps Script checks', () => {
  it('accepts a good report', () => expect(script.validateReport(good(), 'tok', KEYS)).toBe(''))
  it('rejects a bad or missing token', () => {
    expect(script.validateReport({ ...good(), token: 'nope' }, 'tok', KEYS)).toBe('bad token')
    expect(script.validateReport(good(), '', KEYS)).toBe('bad token')
  })
  it('rejects an unknown key, a missing field, long text, and a mismatched question id', () => {
    expect(script.validateReport({ ...good(), key: 'x/y', question_id: 'x/y#1' }, 'tok', KEYS)).toBe('unknown key')
    expect(script.validateReport({ ...good(), device: '' }, 'tok', KEYS)).toBe('missing device')
    expect(script.validateReport({ ...good(), text: 'x'.repeat(501) }, 'tok', KEYS)).toBe('text too long')
    expect(script.validateReport({ ...good(), question_id: 'clock.half/set#h:3:30' }, 'tok', KEYS)).toBe('question_id does not match key')
    expect(script.validateReport('hi', 'tok', KEYS)).toBe('not an object')
  })
  it('stores formula-looking text as text', () => {
    for (const v of ['=1+1', '+1', '-1', '@x']) expect(script.sanitizeCell(v)).toBe(`'${v}`)
    expect(script.sanitizeCell('plain')).toBe('plain')
  })
})
