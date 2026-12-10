# liveline-mobile

Real-time **line and candlestick** charts for React Native — a live price line
that scrolls at the display's refresh rate, with multi-series, an orderbook
stream, candles, momentum, a native interval bar, and native number/time
formatting.

The render loop, all text/number formatting and the interval bar are **native**
(Swift on iOS, Kotlin on Android); the JS side just declares props and pushes
ticks, so a fast feed never re-renders React. It's a port of the API shape of
[**liveline**](https://github.com/benjitaylor/liveline) by Benji Taylor (MIT,
web/React/canvas) — the prop vocabulary matches, so names carry across platforms
— then extended with mobile-native touches (see
[Built for mobile](#built-for-mobile)).

> **Two modes only: line and candle.** Not a general charting framework — no
> generic axes, no arbitrary chart types, no plugin system.

---

## Preview

**Line + momentum** — Directional chevrons on the live dot; the badge tints green up / red down.

https://github.com/user-attachments/assets/c027bacc-cb33-40dc-8cae-75462e793b01

**Candlesticks** — OHLC candles with a live candle that grows its wicks — toggled against line mode.

https://github.com/user-attachments/assets/57a30e0e-b816-4cae-86c7-8173b134d577

**Multi-series** — A prediction market: three outcomes summing to 100%. Tap a chip to toggle a line.

https://github.com/user-attachments/assets/733ed229-13da-4e91-b65a-fd916aec5072

**Orderbook stream** — Resting bid/ask sizes float up behind the price line — green bids, red asks.

https://github.com/user-attachments/assets/aa9e32b1-3716-486d-a0f0-3f1e8d5d9709

**[→ All 16 demos, in the repository README](https://github.com/lewiscasewell/liveline-mobile#preview)** —
time windows, heart rate, CPU, the slow ticker, loading/empty/paused states and
the stress feeds.

---

## Built for mobile

liveline-mobile ports [liveline](https://github.com/benjitaylor/liveline)'s API
and modes — line, candle, multi-series, orderbook, momentum, degen, the interval
bar, crosshair scrubbing — faithfully, then adds what only makes sense once a
chart lives on a phone:

- **A native render loop, decoupled from JS** — drawn on the platform display
  link (`CADisplayLink` / `Choreographer`) at the screen's refresh rate, **120 Hz
  on ProMotion**. `push()` a tick and React never re-renders.
- **Touch, not hover** — crosshair scrubbing is **press-and-hold**: hold to
  inspect (the line to the right dims), release to resume.
- **Haptics** — optional, firing on degen bursts (iOS + Android).
- **Native controls & formatting** — the interval bar is a real native segmented
  control (Liquid Glass on iOS); number/time formatting, `currency`/`locale`
  localization and custom fonts all run natively, per frame.
- **An imperative streaming API** — `value` drives the feed declaratively, or
  `useLiveline().push()` streams through a Nitro `hybridRef`, bypassing React for
  high-frequency feeds.

---

## Contents

- [Preview](#preview) · [Built for mobile](#built-for-mobile)
- [Install](#install) · [Quick start](#quick-start)
- [**Feature reference**](#feature-reference) — every prop, one at a time (data, appearance, momentum & effects, candles, the interval bar, formatting, states, overlays)
- Recipes: [Live data & `useLiveline`](#live-data-push-and-useliveline) · [Custom fonts](#custom-fonts) · [Formatting](#formatting-recipes)
- [Full prop & method reference](#full-prop--method-reference)
- [Platforms](#platforms) · [Swift](#also-available-as-a-swift-package)

---

## Install

```bash
npm  install liveline-mobile react-native-nitro-modules
yarn add     liveline-mobile react-native-nitro-modules
pnpm add     liveline-mobile react-native-nitro-modules
bun  add     liveline-mobile react-native-nitro-modules
```

`react-native-nitro-modules` is a peer dependency (the native runtime). It ships
native code, so it needs the **New Architecture (Fabric)** — which is **on by
default** in current Expo / React Native.

### Expo (recommended)

Works great with Expo — you just need a **development build**, not Expo Go
(custom native code never runs in Expo Go). You **don't** hand-manage `ios/` /
`android/` or run `expo prebuild` yourself — a dev-client build does the prebuild
+ native linking for you, and there's **no config plugin to add** (it autolinks):

```bash
npx expo run:ios       # or: npx expo run:android
# or a cloud build:  eas build --profile development
```

### Bare React Native

```bash
cd ios && pod install
```

Then, either way:

```tsx
import { Liveline, useLiveline } from 'liveline-mobile'
```

---

## Quick start

```tsx
import { useEffect } from 'react'
import { Liveline, useLiveline } from 'liveline-mobile'

export function Chart({ history }: { history: { time: number; value: number }[] }) {
  const { attachHybridRef, push } = useLiveline()

  // Feed live ticks — one call per tick, never per frame. React never re-renders.
  useEffect(() => {
    const id = setInterval(() => push({ time: Date.now() / 1000, value: nextPrice() }), 1000)
    return () => clearInterval(id)
  }, [push])

  return (
    <Liveline
      style={{ height: 320 }}
      data={history}          // initial backfill (see below)
      color="#AB9FF2"
      theme="light"
      badge
      showValue
      valuePrefix="$"
      hybridRef={attachHybridRef()}
    />
  )
}
```

Two things drive a chart:

- **`data`** — the initial history (backfill). It's the *starting* series, not a
  per-frame feed. Send it once (and again when you change timeframe); don't push
  a growing array every tick.
- **`push({ time, value })`** — the live feed. The native ring buffer owns the
  data; the render loop interpolates and scrolls at the display refresh rate.

---

## Feature reference

Every prop, one at a time — what it does, a minimal snippet, and a demo clip. The
props mirror the original web [liveline](https://github.com/benjitaylor/liveline);
where mobile changes the behaviour it's called out (➕ = mobile-only addition).
For task-oriented guides (streaming, fonts, currency/locale) see the
[recipes](#live-data-push-and-useliveline) below.

### Live data

#### `data` — backfill history

The initial series drawn when the chart mounts — a one-off backfill so the chart
opens populated, not from empty. It is **not** the live path: send it once (and
again when the timeframe changes), never a growing array every tick.

```tsx
<Liveline data={history} />   // history: { time: number; value: number }[]
```

https://github.com/user-attachments/assets/683393ca-6680-4c9a-92dc-9db22a461326

#### `value` — the live value

The latest value. Each new `value` is appended and smoothly interpolated to, so a
low-frequency source still scrolls at the display's refresh rate.

```tsx
<Liveline data={history} value={price} />
```

> **⚠️ Use `value` only for low-frequency, React-driven updates.** Props only
> change during a render, so updating `value` live means re-rendering the
> component that renders `<Liveline>` every tick (you drive it from state — a
> `setState` per update). It's that **re-render** — of the component and its
> subtree — that costs, not the prop. At high rates the re-renders saturate the JS
> thread and drop ticks: measured at **60Hz**, only **~40 renders/s** (leaf) or
> **~22/s** (in a real screen), can't keep up — while **`push()` does 0**. The
> chart stays 60fps either way; it's your app's JS thread that gets pegged (laggy
> touches, stalled logic). **For real-time feeds, use
> [`push()`](#push--useliveline--the-imperative-feed).**

https://github.com/user-attachments/assets/683393ca-6680-4c9a-92dc-9db22a461326

#### `push()` / `useLiveline()` — the imperative feed

`useLiveline()` hands you `push()` (and `pushOrderbook()`) wired to the chart via
a Nitro `hybridRef`, so ticks go straight to native — no React re-render per tick.

```tsx
const { push, attachHybridRef } = useLiveline()
useEffect(() => {
  const id = setInterval(() => push({ time: Date.now() / 1000, value: next() }), 100)
  return () => clearInterval(id)
}, [push])

return <Liveline data={history} hybridRef={attachHybridRef()} />
```

https://github.com/user-attachments/assets/30bb1025-70a5-4f03-b47a-d36ca8b2daa2

#### `series` — multiple lines

Several equal-peer lines on one chart. A non-empty `series` replaces
`data`/`value`; each line carries its own `id`, `color`, `label` and backfill
`data`, and streams live via `push(point, seriesId)`. A legend toggles lines.

```tsx
<Liveline
  series={[
    { id: 'yes', color: '#3b82f6', label: 'Yes', data: yesHistory },
    { id: 'no',  color: '#ef4444', label: 'No',  data: noHistory },
  ]}
/>
// live: push({ time, value }, 'yes')
```

https://github.com/user-attachments/assets/733ed229-13da-4e91-b65a-fd916aec5072

#### `onSeriesToggle` — legend toggle callback

Fires when a legend chip shows/hides a line: `(id, visible) => void`.

```tsx
<Liveline series={series} onSeriesToggle={(id, visible) => console.log(id, visible)} />
```

https://github.com/user-attachments/assets/733ed229-13da-4e91-b65a-fd916aec5072

#### `seriesToggleCompact` — dots-only legend

Shows the legend as colour dots without labels. Default `false`.

```tsx
<Liveline series={series} seriesToggleCompact />
```
<!-- 🎥 record: the legend as labels vs compact dots -->

### Appearance

#### `color` — accent

The accent colour the whole palette derives from (line, dot, badge, fill).
Default `#3b82f6`.

```tsx
<Liveline data={data} color='#8b5cf6' />
```
<!-- 🎥 record: same chart in two accent colours -->

#### `theme` — light / dark

Base surface tone for background, grid and text. `'light' | 'dark'`, default
`'dark'`. The chart is otherwise transparent, so it sits on whatever is behind it.

```tsx
<Liveline data={data} theme='light' />
```
<!-- 🎥 record: toggling theme light ↔ dark -->

#### `surfaceColor` ➕ — opaque card

**A mobile extension — the web API has no such prop.** By default the chart is
**transparent** (matching web liveline), so it sits on whatever is behind it — set
a background on the view around it and the chart shows through. When you'd rather
it be a self-contained opaque card, set `surfaceColor` to paint its own
background, independent of `theme`.

```tsx
<Liveline data={data} surfaceColor='#1c1530' />
```
<!-- 🎥 record: transparent chart over a gradient, then an opaque surfaceColor -->

#### `grid` — Y-axis grid & labels

Toggles the horizontal grid lines and their value labels. The time axis is
unaffected. Default `true`.

```tsx
<Liveline data={data} grid={false} />
```
<!-- 🎥 record: Basic chart, grid on → off -->

#### `fill` — area under the line

The gradient fill beneath the curve. Default `true`; set `false` for a bare line.

```tsx
<Liveline data={data} fill={false} />
```
<!-- 🎥 record: same chart with fill on → off -->

#### `padding` — chart insets

Override the plot insets (points): `{ top?, right?, bottom?, left? }`. Any side
you omit keeps its default. Handy to make room for your own chrome, or to tighten
the chart.

```tsx
<Liveline data={data} padding={{ top: 24, right: 12 }} />
```
<!-- 🎥 record: default insets vs a custom padding -->

#### `lineWidth` — stroke width

The line's stroke width in points. Default `2`.

```tsx
<Liveline data={data} lineWidth={4} />
```
<!-- 🎥 record: same chart at lineWidth 2 → 5 -->

#### `badge` — the value pill

The rounded pill that tracks the chart tip and shows the current value. Default
`true`; set `false` to hide it.

```tsx
<Liveline data={data} value={value} badge={false} />
```
<!-- 🎥 record: chart with badge on → off -->

#### `badgeVariant` — pill style

`'default' | 'minimal' | 'accent'` (default `'default'`). `minimal` drops the
tail and uses the surface tone; `accent` fills the pill with the accent colour.

```tsx
<Liveline data={data} value={value} badgeVariant='accent' />
```
<!-- 🎥 record: the three badge variants side by side -->

#### `badgeTail` — the pill's pointer

The pointed tail joining the pill to the live dot. Default `true`; `false` gives
a plain rounded pill (also implied by the `minimal` variant).

```tsx
<Liveline data={data} value={value} badgeTail={false} />
```
<!-- 🎥 record: badge with tail on → off -->

#### `pulse` — the live-dot ring

The pulsing ring radiating from the live dot. Default `true`.

```tsx
<Liveline data={data} value={value} pulse={false} />
```
<!-- 🎥 record: the dot with the pulse ring on → off -->

### Behaviour

#### `lerpSpeed` — interpolation speed

How quickly the line eases toward each new value, `0–1`. Default `0.08`. Lower is
smoother/laggier; higher snaps faster.

```tsx
<Liveline data={data} value={value} lerpSpeed={0.2} />
```
<!-- 🎥 record: a jumpy feed at low vs high lerpSpeed -->

#### `emptyText` — empty state

The text shown, centred, when there's no data yet (and not `loading`). Default
`'No data to display'`.

```tsx
<Liveline data={[]} emptyText='Waiting for feed…' />
```

https://github.com/user-attachments/assets/03a73d38-e4a4-459f-991e-52b3ee8c69a1

#### `haptics` ➕ — tactile feedback

Mobile addition, **on by default** (`true`) — a short haptic on degen bursts
(strong up-moves). Pairs with `degen`; set `haptics={false}` to silence it.

```tsx
<Liveline data={data} value={value} degen haptics />
```

https://github.com/user-attachments/assets/d16fc7b2-3dd6-45ea-a438-2aa68a1da291

### Number & time formatting

Formatting is **native** and runs per frame — no JS on the render path. Instead of
the web's `formatValue`/`formatTime` closures, mobile takes declarative props and
builds the platform formatter (`NumberFormatter` on iOS, `NumberFormat` on
Android). They drive the badge, the value overlay, the crosshair, and the Y-axis
labels alike.

#### `valuePrefix` / `valueSuffix` / `valueDecimals`

The simple path: a leading string, a trailing string, and the fraction-digit
count (default `2`). Grouping separators are applied for the locale.

```tsx
<Liveline data={data} value={value} valuePrefix='$' valueDecimals={0} />
<Liveline data={data} value={hr} valueSuffix=' bpm' valueDecimals={0} />
```
<!-- 🎥 record: the same feed as "$1,234", "1234.00 bpm", "12%" -->

#### `currency` — currency style

An ISO 4217 code (e.g. `'USD'`, `'EUR'`, `'JPY'`). Switches to the locale's
currency style — symbol, placement and the currency's own fraction digits (0 for
JPY, 2 for USD). `valuePrefix`/`valueSuffix`/`valueDecimals` don't apply here.

```tsx
<Liveline data={data} value={value} currency='USD' />   // $9,680.78
```
<!-- 🎥 record: the same value as USD, EUR, JPY -->

#### `locale` — formatting locale

A BCP-47 tag (e.g. `'de-DE'`) controlling grouping/decimal separators and the
currency symbol's placement. Defaults to the device locale.

```tsx
<Liveline data={data} value={value} currency='EUR' locale='de-DE' />  // 9.680,78 €
```
<!-- 🎥 record: one value under en-US vs de-DE -->

#### `useGrouping` — thousands separators

Whether to group the integer part (`1,234,567`). Default `true`.

```tsx
<Liveline data={data} value={value} useGrouping={false} />
```
<!-- 🎥 record: a large value with grouping on → off -->

#### `fontFamily` — custom font

Renders numbers and labels in a custom font (a bundled font on Expo/RN, resolved
natively). Falls back to the tabular monospace default.

```tsx
<Liveline data={data} value={value} fontFamily='Inter' />
```
<!-- 🎥 record: default font vs a bundled custom font -->

#### `fontDesign` ➕ — system font design

Picks a design of the *system* font for all chart text (axis labels, badge,
crosshair tooltip, value overlay, interval bar, legend) when `fontFamily` is
unset or not registered. This is how you reach Apple's **SF Pro Rounded**: it's a
design of the system font, not a named family, so `fontFamily` can't name it.
Numeric labels keep monospaced (tabular) digits in every design, so ticking
values don't jitter.

`'default' | 'rounded' | 'monospaced' | 'serif'` — default `'monospaced'` (the
chart's long-standing SF Mono look; in that design the interval bar and legend
keep the regular system font).

| Design | iOS | Android |
| --- | --- | --- |
| `'default'` | SF Pro | Roboto (sans-serif) |
| `'rounded'` | SF Pro Rounded | Roboto (sans-serif) — Android has no system rounded face |
| `'monospaced'` | SF Mono | system monospace |
| `'serif'` | New York | system serif |

```tsx
<Liveline data={data} value={value} fontDesign='rounded' />
```
<!-- 🎥 record: monospaced vs rounded -->

### Momentum & effects

#### `momentum` — direction cues

Directional chevrons on the live dot and a green-up / red-down tint on the badge.
`'off' | 'auto' | 'up' | 'down' | 'flat'` (default `'auto'`, which detects
direction from the recent slope; the explicit values force it).

```tsx
<Liveline data={data} value={value} momentum='auto' />
```

https://github.com/user-attachments/assets/c027bacc-cb33-40dc-8cae-75462e793b01

#### `scrub` — press-and-hold crosshair

Touch and hold to inspect a point: a crosshair snaps to the line, the value +
time show, and the line to the right of your finger dims. Release to resume.
Default `true`.

```tsx
<Liveline data={data} value={value} scrub />
```
<!-- 🎥 record: pressing and dragging along the line, crosshair + values -->

#### `onScrub` ➕ — read the scrubbed point

Reports what the crosshair is inspecting, so React can drive its own UI from it
(a headline price, a date readout, an animation). The point is **snapped** to
the nearest real sample (line mode) or the hovered candle's `{ time, close }`
(candle mode). It fires **only when the snapped point changes** — not every
frame — and with `null` when the finger lifts, so it's cheap to `setState`
from. Not emitted in multi-series mode.

```tsx
const [inspected, setInspected] = useState<LivelinePoint | null>(null)

<Text>{inspected ? fmt(inspected.value) : fmt(live)}</Text>
<Liveline data={data} hybridRef={attachHybridRef()} onScrub={setInspected} />
```

The live feed still bypasses React (`push()`); only the scrub changes cross the
bridge. Try the *Scrub readout* demo in [`examples/rn`](../../examples/rn).
<!-- 🎥 record: scrubbing with a headline readout following the crosshair -->

#### `tooltipY` / `tooltipOutline` — crosshair tooltip

Tune the scrub tooltip: `tooltipY` is the tooltip text's vertical offset in points
(default `14`); `tooltipOutline` strokes an outline behind the text for legibility
over the line (default `true`).

```tsx
<Liveline data={data} value={value} tooltipY={20} tooltipOutline={false} />
```
<!-- 🎥 record: scrubbing, tooltip offset + outline on vs off -->

#### `exaggerate` — amplify small moves

Tightens the Y-axis around the recent range so tiny fluctuations fill the height
(e.g. a heart-rate or temperature line). Default `false`.

```tsx
<Liveline data={data} value={bpm} exaggerate valueSuffix=' bpm' />
```

https://github.com/user-attachments/assets/f07bf958-67d0-4b06-a8c6-74bcce0bcdc2

#### `showValue` / `valueMomentumColor` — the big number

`showValue` draws the current value large, over the chart. `valueMomentumColor`
tints that number green/red by momentum. Both default `false`.

```tsx
<Liveline data={data} value={value} showValue valueMomentumColor currency='USD' />
```

https://github.com/user-attachments/assets/cd6a9511-2431-4e59-933c-8509a211f6a4

#### `degen` — burst + shake

Confetti-style particle bursts and a screen shake on strong up-moves. Pairs with
`momentum` and `haptics`. Default `false`.

```tsx
<Liveline data={data} value={value} degen momentum='auto' badgeVariant='accent' haptics />
```

https://github.com/user-attachments/assets/d16fc7b2-3dd6-45ea-a438-2aa68a1da291

### Candles

#### `mode` — line or candle

`'line' | 'candle'` (default `'line'`). In candle mode the chart draws OHLC
candlesticks instead of the line.

```tsx
<Liveline mode='candle' candles={candles} liveCandle={live} candleWidth={3} />
```

https://github.com/user-attachments/assets/57a30e0e-b816-4cae-86c7-8173b134d577

#### `candles` / `candleWidth` / `liveCandle`

`candles` is the OHLC history (`{ time, open, high, low, close }[]`); `candleWidth`
is the seconds each candle spans; `liveCandle` is the currently-forming candle,
updated every tick so its wicks grow in place until the bucket rolls over.

```tsx
<Liveline mode='candle' candles={history} candleWidth={3} liveCandle={live} />
```

https://github.com/user-attachments/assets/57a30e0e-b816-4cae-86c7-8173b134d577

#### candle ↔ line morph

Flipping `mode` between `'candle'` and `'line'` **animates** the transition — the
candles collapse toward their closes while the line draws in (from `data`/`value`).
So provide `data` (the tick line) alongside `candles` if you want the morph, and
just toggle `mode`. There's no separate "line mode" prop — see
[divergences](../../PARITY.md#deliberate-divergences).

```tsx
<Liveline mode={showCandles ? 'candle' : 'line'} data={ticks} candles={history} liveCandle={live} candleWidth={3} />
```

https://github.com/user-attachments/assets/57a30e0e-b816-4cae-86c7-8173b134d577

### The interval bar

#### `window` — visible span

The visible time window, in seconds (default `30`). Changing it smoothly zooms.

```tsx
<Liveline data={data} window={60} />
```

https://github.com/user-attachments/assets/5b2c9c1e-e9ca-4630-9f41-bb8b2566a06a

#### `windows` / `windowStyle` / `onWindowChange` — the native bar

Passing `windows` renders a **native** interval bar (e.g. 30s / 1m / 5m) below the
chart; tapping a chip smoothly zooms and fires `onWindowChange(secs)`.
`windowStyle` (`'default' | 'rounded' | 'text'`) styles it (iOS; the Android bar
has a single pill style for now).

```tsx
<Liveline
  data={data}
  windows={[{ label: '30s', secs: 30 }, { label: '1m', secs: 60 }, { label: '5m', secs: 300 }]}
  windowStyle='rounded'
  onWindowChange={(secs) => console.log(secs)}
/>
```

https://github.com/user-attachments/assets/5b2c9c1e-e9ca-4630-9f41-bb8b2566a06a

### States

#### `loading` — connecting

A breathing placeholder line while data is loading; when it clears, the chart
morphs into the (backfilled) data. Default `false`.

```tsx
<Liveline data={history} loading={isConnecting} />
```

https://github.com/user-attachments/assets/7162e90e-553a-49e6-b72f-696b402ee988

#### `paused` — freeze scrolling

Freezes the chart's scroll while data keeps arriving underneath; on resume it
catches up. Default `false`.

```tsx
<Liveline data={data} value={value} paused={isPaused} />
```

https://github.com/user-attachments/assets/0bacdaa3-8d21-4d45-8272-fd148d2e2b1c

### Overlays

#### `referenceLine` — a fixed marker

A horizontal line at a fixed value with an optional label, always kept in view by
the autoscale. `{ value, label? }`.

```tsx
<Liveline data={data} value={value} referenceLine={{ value: 67500, label: 'Above $67,500' }} />
```

https://github.com/user-attachments/assets/a3fc4e50-5400-49b9-9cfe-adafe19145dd

#### `orderbook` — depth stream

Bid/ask depth (`{ bids, asks }`, each `[price, size][]`). Resting sizes float up
behind the price line — green bids, red asks — faster when the price is moving.
Stream it live via `useLiveline().pushOrderbook()`.

```tsx
const { pushOrderbook } = useLiveline()
// each tick: pushOrderbook({ bids: [[price - d, size], …], asks: [[price + d, size], …] })
```

https://github.com/user-attachments/assets/aa9e32b1-3716-486d-a0f0-3f1e8d5d9709

---

## Recipes

Task-oriented guides that cut across several props. The per-prop details live in
the [Feature reference](#feature-reference) above.

### Live data: `push()` and `useLiveline`

`useLiveline()` owns the imperative handle so you never touch `hybridRef`
plumbing:

```tsx
const { attachHybridRef, push } = useLiveline()
// …
<Liveline data={history} hybridRef={attachHybridRef()} />
push({ time, value })   // safe no-op until the chart mounts
```

To call `push()` from a component *other* than the one rendering `<Liveline>`,
wrap a subtree in `<LivelineProvider>` — a `<Liveline>` inside it auto-registers
its handle, and `useLiveline().push()` anywhere in the subtree targets it (no
`hybridRef` wiring at all):

```tsx
<LivelineProvider>
  <Liveline data={history} />      {/* auto-registers */}
  <PriceFeed />                    {/* calls useLiveline().push() */}
</LivelineProvider>
```

**`push()` auto-buckets to the window.** It commits one point roughly every
`window / 300` seconds and slides the head between commits — so a fast feed on a
30-minute window paints at that window's resolution, and a live window keeps
every tick. Just call it once per data tick; no per-window bookkeeping.

> Pre-decimate history to roughly the visible resolution (a few hundred points).
> The chart draws ~one point per pixel and the native buffer holds ~8192; a dev
> warning fires above ~4000 points.

---

### Custom fonts


Set **`fontFamily`** to change the font of *all* chart text — the value overlay,
badge, axis, crosshair/OHLC readout, orderbook labels and the interval bar.

Following the usual RN pattern, **fonts are referenced by name, not bundled by
the library.** Register the family in *your* app, then pass its name:

**Expo:**
```ts
// app.json → expo-font plugin, or at runtime:
import { useFonts } from 'expo-font'
useFonts({ Inter: require('./assets/Inter-Regular.ttf') })
```
**Bare RN:** drop the `.ttf`/`.otf` in your assets and run
`npx react-native-asset`.

```tsx
<Liveline data={history} fontFamily="Inter" />
```

Numeric labels always keep **monospaced digits** (so ticking values don't
jiggle), whatever the family. An unregistered name falls back to the system
font — it never crashes.

---

### Formatting recipes

All numbers are formatted **natively** (per frame, across many labels), so
formatting is declarative — you can't pass a JS formatter callback.

### `currency` vs `valuePrefix`

These are two different jobs — this is the bit people confuse:

| Want | Use | Example |
| --- | --- | --- |
| **Money** | `currency` | `currency="USD"` → `$1,234.56`; `currency="EUR" locale="de-DE"` → `1.234,56 €` |
| **A non-currency unit** | `valuePrefix` / `valueSuffix` | `valueSuffix=" bpm"` → `72 bpm`; `valuePrefix="$"` → `$1234.56` |

- **`currency`** (ISO 4217, type-safe autocomplete) formats values as **localized
  currency** — the symbol, its placement, *and* the currency's default decimals
  (0 for JPY, 2 for USD) all follow the locale. It **ignores** `valuePrefix`/
  `valueSuffix`/`valueDecimals`.
- **`valuePrefix`/`valueSuffix`** are plain affixes for units (`%`, `bpm`, `×`).
  Use `valueDecimals` and `useGrouping` alongside them.

```tsx
<Liveline currency="JPY" />                 // ¥1,235   (0 decimals, localized)
<Liveline valuePrefix="$" valueDecimals={2} />  // $1234.56 (plain)
<Liveline valueSuffix=" bpm" valueDecimals={0} />// 72 bpm
```

### Localization

Formatting is **device-locale by default** (correct decimal/grouping separators,
localized month names & field order, 12/24-hour), and overridable:

- **`locale`** (BCP-47, e.g. `"de-DE"`) overrides the device locale for **both
  numbers and time**. Defaults to the device locale.
- **`useGrouping`** toggles thousands separators (default: on).

```tsx
<Liveline currency="EUR" locale="de-DE" />   // 1.234,56 €, and de-DE time labels
```

> `currency` is a finite ISO 4217 union so typos are caught at compile time;
> `locale` is a plain string because BCP-47 is open-ended.

---

## Full prop & method reference

**Data & mode:** `data` · `value` · `series` · `orderbook` · `mode` · `candles` ·
`candleWidth` · `liveCandle` · `onModeChange`
**Appearance:** `color` · `theme` · `surfaceColor` · `fontFamily` · `fontDesign` ·
`lineWidth`
**Formatting:** `valuePrefix` · `valueSuffix` · `valueDecimals` · `currency` ·
`locale` · `useGrouping`
**Overlay & badge:** `showValue` · `valueMomentumColor` · `badge` · `badgeTail` ·
`badgeVariant`
**Momentum / effects:** `momentum` · `degen` · `haptics` · `pulse`
**Interval bar:** `windows` · `window` · `windowStyle` · `onWindowChange`
**Behaviour:** `grid` · `fill` · `scrub` · `onScrub` · `tooltipY` · `tooltipOutline` ·
`padding` · `exaggerate` · `paused` · `loading` · `emptyText` · `referenceLine` ·
`lerpSpeed`
**Multi-series:** `series` · `seriesToggleCompact` · `onSeriesToggle`
**Imperative** (from `useLiveline()`): `attachHybridRef()` · `push(point, seriesId?)` ·
`pushOrderbook({ bids, asks })`

---

## Platforms

| Platform | Status |
| --- | --- |
| **iOS** | ✅ Shipping (Swift `LivelineKit`, iOS 16+) |
| **Android** | ✅ Supported (Kotlin, Android 7+ / minSdk 24) — beta |

The API is identical across platforms — the same JavaScript renders on both. The
Android renderer is a native `Canvas`/`Choreographer` port of the engine, at
full feature parity for the core: line & candle modes, multi-series, the
orderbook stream, momentum, degen, the value overlay, reference lines,
`exaggerate`, loading/paused, press-and-hold scrubbing, the interval bar
(`windows` / `onWindowChange`), plus `haptics`, `surfaceColor`, `fontFamily`,
and `currency` / `locale` number formatting.

The one native-styling difference: `windowStyle` variants only apply on iOS —
the Android interval bar has a single pill style. This is a deliberate
divergence (each platform styles that control natively); your JavaScript is
identical either way.

### Also available as a Swift package

The engine, `LivelineKit`, is a plain Swift Package (Swift 5.9+, iOS 16+) with a
SwiftUI `Liveline` view whose modifier names match these props — usable directly,
without React Native. See the [repository](https://github.com/lewiscasewell/liveline-mobile)
for the Swift API and the full example app.

## Credit

The API shape (prop names, modes, momentum semantics) is ported from
[**liveline**](https://github.com/benjitaylor/liveline) by Benji Taylor, MIT —
the original web/React/canvas library this is based on. See also his
[write-up](https://benji.org/liveline).

liveline-mobile adds the mobile-native layer on top (see
[Built for mobile](#built-for-mobile)).

## Licence

MIT.
