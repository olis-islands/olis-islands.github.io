import { useEffect, useState } from 'react'
import { useSearchParams } from 'react-router-dom'

// QA mode (qa/README.md): open any play link with ?qa=1 and every question shows a stable id a tester can paste into a bug report.
// Problem reports (docs/specs/qa-automation.md, D31): the report button exists only in QA mode AND in a build that has the script URL.
// The flag lives in memory only, so it stays on while the tester moves around the app and is gone after a reload.
let latched = false

export function useQaMode(): boolean {
  const [params] = useSearchParams()
  const flag = params.get('qa') === '1'
  useEffect(() => {
    if (flag) latched = true
  }, [flag])
  return flag || latched
}

/** Stable per question content: the same item always gets the same id, whatever the random order of the round. */
export const qaQuestionId = (skillId: string, gameId: string, itemKey: string) => `${skillId}/${gameId}#${itemKey}`

export function QaBadge({ id, n, total }: { id: string; n: number; total?: number }) {
  return (
    <button type="button" className="qa-badge" title="Copy"
      style={{ display: 'block', margin: '8px auto 0', padding: '4px 10px', font: '12px/1.4 monospace', direction: 'ltr',
        color: 'var(--mute)', background: 'var(--card)', border: '1px dashed var(--line)', borderRadius: 8, cursor: 'copy' }}
      onClick={() => void navigator.clipboard?.writeText(id)}>
      QA {n}{total ? `/${total}` : ''} · {id}
    </button>
  )
}

/* ---------- problem reports (D31) ---------- */

export const QA_REPORT_MAX = 500

export interface QaReportConfig { url: string; token: string; version: string }

/** The build settings. Empty URL = a normal build: no report button and no request to Google. */
export const qaReportConfig = (): QaReportConfig => ({
  url: String(import.meta.env.VITE_QA_REPORT_URL ?? ''),
  token: String(import.meta.env.VITE_QA_REPORT_TOKEN ?? ''),
  version: String(import.meta.env.VITE_APP_VERSION ?? 'dev'),
})

export const qaReportEnabled = (config: QaReportConfig, qaMode: boolean) => qaMode && config.url !== ''

/** "Chrome 131, macOS, mouse" from a user agent: enough to reproduce, nothing that identifies a person. */
export function describeDevice(ua: string, touch: boolean): string {
  const browser = /Edg\/(\d+)/.exec(ua) ? `Edge ${/Edg\/(\d+)/.exec(ua)![1]}`
    : /Firefox\/(\d+)/.exec(ua) ? `Firefox ${/Firefox\/(\d+)/.exec(ua)![1]}`
    : /(?:Chrome|CriOS)\/(\d+)/.exec(ua) ? `Chrome ${/(?:Chrome|CriOS)\/(\d+)/.exec(ua)![1]}`
    : /Version\/(\d+)[\d.]* .*Safari/.exec(ua) ? `Safari ${/Version\/(\d+)/.exec(ua)![1]}` : 'Browser?'
  const os = /iPhone|iPad|iPod/.test(ua) ? 'iOS' : /Android/.test(ua) ? 'Android' : /Mac OS X/.test(ua) ? 'macOS'
    : /Windows/.test(ua) ? 'Windows' : /Linux|CrOS/.test(ua) ? 'Linux' : 'OS?'
  return `${browser}, ${os}, ${touch ? 'touch' : 'mouse'}`
}

export interface QaReportInput {
  gameKey: string
  questionId: string
  text: string
  userAgent: string
  touch: boolean
  width: number
  height: number
  ratio: number
}

/** What is sent. No profile, name, avatar, grade or progress. */
export function buildQaReport(input: QaReportInput, config: QaReportConfig) {
  return {
    token: config.token,
    key: input.gameKey,
    question_id: input.questionId,
    text: input.text.trim().slice(0, QA_REPORT_MAX),
    device: describeDevice(input.userAgent, input.touch),
    screen: `${input.width}x${input.height} @${input.ratio}`,
    app_version: config.version,
  }
}

/**
 * Posts as text/plain with no-cors so the browser needs no preflight. The reply is opaque: "true" means the request left the
 * browser, and the report is confirmed when it appears in the sheet's Reports tab.
 */
export async function sendQaReport(
  config: QaReportConfig, report: ReturnType<typeof buildQaReport>, post: typeof fetch = fetch,
): Promise<boolean> {
  try {
    await post(config.url, { method: 'POST', mode: 'no-cors', headers: { 'Content-Type': 'text/plain' }, body: JSON.stringify(report) })
    return true
  } catch {
    return false
  }
}

export function QaReport({ gameKey, questionId, config }: { gameKey: string; questionId: string; config: QaReportConfig }) {
  const [open, setOpen] = useState(false)
  const [text, setText] = useState('')
  const [state, setState] = useState<'idle' | 'sending' | 'sent' | 'failed'>('idle')
  const box = { display: 'block', margin: '8px auto 0', maxWidth: 420, direction: 'ltr' as const, font: '14px/1.4 system-ui' }

  const send = async () => {
    setState('sending')
    const ok = await sendQaReport(config, buildQaReport({
      gameKey, questionId, text, userAgent: navigator.userAgent, touch: navigator.maxTouchPoints > 0,
      width: window.innerWidth, height: window.innerHeight, ratio: window.devicePixelRatio,
    }, config))
    setState(ok ? 'sent' : 'failed')
    if (ok) { setText(''); setOpen(false) }
  }

  if (!open) {
    return (
      <div style={box}>
        <button type="button" className="qa-report-open" onClick={() => { setState('idle'); setOpen(true) }}
          style={{ padding: '6px 12px', font: 'inherit', color: 'var(--ink)', background: 'var(--card)', border: '1px solid var(--line)', borderRadius: 8 }}>
          Report a problem
        </button>
        {state === 'sent' && <span role="status" className="qa-report-status" style={{ marginInlineStart: 8, color: 'var(--ok)' }}>Sent</span>}
      </div>
    )
  }
  // Typing must not reach the game's own key handlers (number pads, arrow keys).
  return (
    <div style={box} onKeyDown={e => e.stopPropagation()}>
      <textarea className="qa-report-text" aria-label="What went wrong?" maxLength={QA_REPORT_MAX} rows={3} value={text}
        onChange={e => setText(e.target.value)} placeholder="What went wrong?"
        style={{ width: '100%', boxSizing: 'border-box', font: 'inherit', color: 'var(--ink)', background: 'var(--card)', border: '1px solid var(--line)', borderRadius: 8, padding: 8 }} />
      <div style={{ display: 'flex', gap: 8, marginTop: 6, alignItems: 'center' }}>
        <button type="button" className="qa-report-send" disabled={!text.trim() || state === 'sending'} onClick={() => void send()}
          style={{ padding: '6px 12px', font: 'inherit', color: 'var(--on-accent)', background: 'var(--code)', border: 0, borderRadius: 8 }}>
          {state === 'sending' ? 'Sending…' : 'Send'}
        </button>
        <button type="button" onClick={() => setOpen(false)}
          style={{ padding: '6px 12px', font: 'inherit', color: 'var(--ink)', background: 'transparent', border: '1px solid var(--line)', borderRadius: 8 }}>
          Cancel
        </button>
        <span style={{ color: 'var(--mute)', fontSize: 12 }}>{text.length}/{QA_REPORT_MAX}</span>
        {state === 'failed' && <span role="alert" style={{ color: 'var(--bad)' }}>Not sent. Your text is kept; try again.</span>}
      </div>
    </div>
  )
}
