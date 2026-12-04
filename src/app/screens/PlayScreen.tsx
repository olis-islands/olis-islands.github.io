import { useEffect, useRef, useState } from 'react'
import { Link, Navigate, useParams } from 'react-router-dom'
import { dueItems, type Stars } from '../../core/adaptive/adaptive'
import { phrases, say, sfx, stop } from '../../core/audio/audio'
import { advance, attempt, startSession, type SessionState } from '../../core/engine/session'
import { pick } from '../../core/engine/random'
import type { GameDef, IslandDef, SkillDef } from '../../core/engine/types'
import { easierStep, isChallenge } from '../../core/progress/path'
import { skillLeitner } from '../../core/progress/progress'
import { useStore } from '../../core/storage/store'
import { Mascot, type Mood } from '../../ui/Mascot'
import { OliHelp } from '../../ui/OliHelp'
import { StickerProgress, goodRounds } from '../../ui/StickerProgress'
import { findIsland, findSkill } from '../islands'
import { QaBadge, QaReport, qaQuestionId, qaReportConfig, qaReportEnabled, useQaMode } from '../qa'
import { TopBar } from '../TopBar'
import { SprintRound } from './SprintRound'

const NEXT_DELAY_MS = 1100
const GOOD = ['app.good.1', 'app.good.2', 'app.good.3', 'app.good.4']

export function PlayScreen() {
  const { islandId, skillId, gameId } = useParams()
  const island = findIsland(islandId)
  const skill = findSkill(island, skillId)
  const game = skill?.games.find(g => g.id === gameId)
  // Soft locks (D19): any skill can be played; nothing redirects away.
  if (!island || !skill || !game) return <Navigate to="/" replace />
  // Remount on replay so every round starts fresh.
  if (game.sprint) return <SprintRound key={`${skill.id}/${game.id}`} island={island} skill={skill} game={game} />
  return <Round key={`${skill.id}/${game.id}`} island={island} skill={skill} game={game} />
}

function Round({ island, skill, game }: { island: IslandDef; skill: SkillDef; game: GameDef }) {
  const autoSpeak = useStore(s => s.current?.autoSpeak ?? false)
  const recordRound = useStore(s => s.recordRound)
  // Items due for review, fixed for the lifetime of this round screen.
  const [review] = useState(() =>
    dueItems(skillLeitner(useStore.getState().progress, skill.id), Date.now(), k => game.accepts?.(k) ?? false))
  const [s, setS] = useState<SessionState>(() => startSession(game, Math.random, review))
  // A stretch skill (D19) opens with Oli saying it is harder but fine to try, once per round screen.
  const [stretch] = useState(() => { const st = useStore.getState(); return isChallenge(st.progress, skill, st.current?.grade ?? 0) })
  const introduced = useRef(false)
  const [feedback, setFeedback] = useState<{ id: string; mood: Mood } | null>(null)
  const [result, setResult] = useState<{ stars: Stars; newlyMastered: boolean } | null>(null)
  const busy = useRef(false)
  const qa = useQaMode()
  const reportConfig = qaReportConfig()

  useEffect(() => {
    if (s.done) return
    const intro = stretch && !introduced.current
    introduced.current = true
    const question = typeof s.question.say === 'string' ? [s.question.say] : s.question.say
    if (intro) void say(autoSpeak ? ['app.challenge', ...question] : 'app.challenge')
    else if (autoSpeak) void say(s.question.say)
  }, [autoSpeak, s.question, s.done, stretch])
  useEffect(() => stop, [])

  const onAttempt = (correct: boolean) => {
    if (busy.current) return
    const next = attempt(s, correct)
    setS(next)
    if (!correct) {
      sfx.oops()
      setFeedback({ id: 'app.tryAgain', mood: 'encouraging' })
      // When this miss turns the aid on, the game speaks its hint instead (saying both would cut one off).
      if (!(next.aid && !s.aid)) void say('app.tryAgain')
      return
    }
    busy.current = true
    sfx.good()
    const id = pick(Math.random, GOOD)
    setFeedback({ id, mood: 'happy' })
    void say(id)
    setTimeout(async () => {
      busy.current = false
      setFeedback(null)
      const after = advance(next, game, Math.random, review)
      setS(after)
      if (after.done) {
        const outcome = await recordRound({
          skillId: skill.id, sticker: skill.sticker, firstTry: after.firstTry, missed: after.missed,
          total: after.length, at: Date.now(),
        })
        setResult(outcome)
        sfx.win()
        // A 3-star round that didn't master the skill yet (D7 needs two): tell the child one more such round earns the sticker.
        const oneMore = outcome.stars === 3 && !useStore.getState().progress.skills[skill.id]?.mastered
        // A weak round with an easier step not yet mastered suggests it (D19); the results screen links to it.
        const easier = outcome.stars === 1 && !!easierStep(useStore.getState().progress, island, skill)
        void say(outcome.newlyMastered ? ['app.end.' + outcome.stars, 'app.mastered'] : oneMore ? ['app.end.3', 'app.oneMore'] : easier ? ['app.end.1', 'app.tryEasier'] : 'app.end.' + outcome.stars)
      }
    }, NEXT_DELAY_MS)
  }

  const color = { ['--c' as string]: `var(${island.color})` }
  if (result) return <Results island={island} skill={skill} result={result} firstTry={s.firstTry.length} total={s.length} onAgain={() => {
    setResult(null)
    setS(startSession(game, Math.random, review))
  }} />

  const Game = game.component
  const dots = Array.from({ length: s.length }, (_, i) => <i key={i} className={`dot ${i < s.index ? 'done' : i === s.index ? 'now' : ''}`} />)

  return (
    <>
      <TopBar back={`/island/${island.id}`} />
      <div className="dots" style={color}>{dots}</div>
      <div className="card" style={{ ...color, borderColor: `var(${island.color})` }}>
        <Game key={`${s.index}:${s.question.itemKey}`} question={s.question} aid={s.aid} onAttempt={onAttempt} />
        <div className="fb" aria-live="polite">{feedback && phrases[feedback.id]}</div>
      </div>
      {qa && <QaBadge id={qaQuestionId(skill.id, game.id, s.question.itemKey)} n={s.index + 1} total={s.length} />}
      {qaReportEnabled(reportConfig, qa) && <QaReport key={qaQuestionId(skill.id, game.id, s.question.itemKey)} config={reportConfig} gameKey={`${skill.id}/${game.id}`} questionId={qaQuestionId(skill.id, game.id, s.question.itemKey)} />}
      <div style={{ marginTop: 16 }}>
        {game.help
          ? <OliHelp key={`${s.index}:${s.question.itemKey}`} mood={feedback?.mood ?? 'idle'}
              instruction={s.question.say} entries={game.help(s.question)} />
          : <Mascot mood={feedback?.mood ?? 'idle'} speak={s.question.say} size={80} text={feedback ? undefined : phrases['app.replay']} />}
      </div>
    </>
  )
}

interface ResultsProps {
  island: IslandDef
  skill: SkillDef
  result: { stars: Stars; newlyMastered: boolean }
  firstTry: number
  total: number
  onAgain: () => void
}

function Results({ island, skill, result, firstTry, total, onAgain }: ResultsProps) {
  const sp = useStore(st => st.progress.skills[skill.id])
  const mastered = !!sp?.mastered
  const easier = useStore(st => (result.stars === 1 ? easierStep(st.progress, island, skill) : undefined))
  return (
    <>
      <TopBar back={`/island/${island.id}`} />
      <div className="card" style={{ textAlign: 'center', borderColor: `var(${island.color})` }}>
        <div className="pop" style={{ fontSize: 80 }}>{'⭐'.repeat(result.stars)}</div>
        <h1>{phrases['app.end.' + result.stars]}</h1>
        <p className="sub">{firstTry} מתוך {total} בניסיון הראשון</p>
        {result.stars === 3 && !result.newlyMastered && !mastered && (
          <p className="pop" style={{ fontSize: 24, fontWeight: 800, ['--c' as string]: `var(${island.color})` }}>
            <span style={{ display: 'block', marginBottom: 8 }}><StickerProgress sticker={skill.sticker} good={goodRounds(sp?.rounds)} size={72} /></span>
            {phrases['app.oneMore']}
          </p>
        )}
        {result.newlyMastered && (
          <p className="pop" style={{ fontSize: 26, fontWeight: 800 }}>
            <span style={{ fontSize: 64, display: 'block' }}>{skill.sticker}</span>{phrases['app.mastered']}
          </p>
        )}
        {easier && easier.games[0] && <p className="sub">{phrases['app.tryEasier']}</p>}
        <div style={{ display: 'flex', gap: 14, justifyContent: 'center', marginTop: 20, flexWrap: 'wrap' }}>
          {easier && easier.games[0] && (
            <Link className="pill" to={`/play/${island.id}/${easier.id}/${easier.games[0].id}`}>{easier.sticker} {easier.title}</Link>
          )}
          <button className="cta" onClick={onAgain} autoFocus>שחקו שוב</button>
          <Link className="pill" to={`/island/${island.id}`}>משחק אחר</Link>
        </div>
      </div>
      <div style={{ marginTop: 16 }}><Mascot mood="happy" size={90} /></div>
    </>
  )
}
