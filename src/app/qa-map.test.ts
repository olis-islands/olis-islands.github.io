import { describe, expect, it } from 'vitest'
import { islands } from './islands'

// The manual-QA test map (qa/README.md). `npm run qa:map` rewrites qa/test-map.csv (vitest -u); a plain test run fails if it is stale.
const SITE = 'https://olis-islands.github.io/'

const HEADER = [
  'key', 'map_order', 'group', 'island', 'island_title', 'skill_order', 'skill', 'skill_title', 'grade', 'requires',
  'game', 'game_title', 'component', 'flags', 'deep_link', 'spec',
]

const cell = (v: string | number) => {
  const s = String(v)
  return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s
}

const SPEC: Record<string, string> = { hebrew: 'hebrew-letters', math: 'math-k2.md and math-grade2..6', clock: 'clock', reading: 'reading', thinking: 'thinking', english: 'english', coding: 'coding and coding-grade3-6', networks: 'networks' }

export function buildQaMap(): string {
  const ordered = [...islands.filter(i => i.tier === 'base'), ...islands.filter(i => i.tier === 'advanced')]
  const rows: string[][] = []
  ordered.forEach((island, ii) => {
    island.skills.forEach((skill, si) => {
      for (const game of skill.games) {
        const flags = [
          game.sprint ? 'timed-arena' : '',
          game.help ? 'oli-help' : '',
          island.id === 'english' ? 'ltr-browser-voice' : '',
        ].filter(Boolean).join(' ')
        rows.push([
          `${skill.id}/${game.id}`, String(ii + 1), island.tier, island.id, island.title, String(si + 1), skill.id, skill.title,
          String(skill.grade), skill.requires.join(' '), game.id, game.title,
          game.component.displayName ?? game.component.name ?? '', flags,
          `${SITE}#/play/${island.id}/${skill.id}/${game.id}?qa=1`, `docs/specs/${SPEC[island.id] ?? island.id}`,
        ])
      }
    })
  })
  return [HEADER, ...rows].map(r => r.map(cell).join(',')).join('\n') + '\n'
}

describe('qa-map', () => {
  const csv = buildQaMap()

  it('has unique keys and covers every island', () => {
    const keys = csv.trim().split('\n').slice(1).map(l => l.split(',')[0])
    expect(new Set(keys).size).toBe(keys.length)
    for (const i of islands) expect(csv).toContain(`,${i.id},`)
  })

  it('matches the committed qa/test-map.csv (run `npm run qa:map` to update)', async () => {
    await expect(csv).toMatchFileSnapshot('../../qa/test-map.csv')
  })
})
