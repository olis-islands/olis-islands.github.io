import { describe, expect, it } from 'vitest'
import { qaQuestionId } from './qa'
import { islands } from './islands'
import { seeded } from '../core/engine/random'

describe('qaQuestionId', () => {
  it('is skill/game#itemKey', () => {
    expect(qaQuestionId('clock.half', 'read', 'h:3:30')).toBe('clock.half/read#h:3:30')
  })

  it('is stable: the same seed gives the same ids, and every id starts with its map key', () => {
    for (const island of islands) for (const skill of island.skills) for (const game of skill.games) {
      const ask = () => qaQuestionId(skill.id, game.id, game.generate({ rng: seeded(7), avoid: new Set() }).itemKey)
      expect(ask()).toBe(ask())
      expect(ask().startsWith(`${skill.id}/${game.id}#`)).toBe(true)
    }
  })
})
