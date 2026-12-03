import { useEffect } from 'react'
import { useSearchParams } from 'react-router-dom'

// QA mode (qa/README.md): open any play link with ?qa=1 and every question shows a stable id a tester can paste into a bug report.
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
