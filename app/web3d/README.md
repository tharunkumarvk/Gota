# The 3D dream world (three.js)

This folder makes `app/assets/world/world.html`, the 3D scene on the home
screen: a floating island, the safety base, your dream being built, the
stepping-stone path and your little avatar.

## Build it

```bash
npm install      # once
npm run build    # writes ../assets/world/world.html
```

You can open `world.html` in Chrome on your computer to look at it. It shows
a sample bike. Drag to spin, scroll to zoom.

## How it works

- `src/world.js` draws everything from simple shapes in code (boxes,
  cylinders, rings), so there are no 3D model files to download.
- Each dream has a builder that returns its parts, for example a bike's frame,
  wheels, engine, seat, lights and tank. A part appears when your progress
  reaches its share (the same numbers as `dreams.json`). Parts not built yet
  show as see-through ghosts.
- `build.mjs` bundles `world.js` and three.js into one plain script with
  esbuild and puts it inside one html file. Android blocks JavaScript
  modules loaded from app files, so one file is the simple fix.

## Talking to Flutter

Flutter calls:

```js
window.DreamWorld.setState({
  dreamId: 'bike', color: '#ff5a5f',
  progress: 0.4,          // 0 to 1
  safetyProgress: 1,      // 0 to 1
  stones: [{ type: 'saving', done: true }, ...],
  currentIndex: 3,
});
window.DreamWorld.celebrate();
```

The page sends back messages through `FlutterWorld.postMessage`:
`ready`, `stoneTap`, `dreamTap`, `celebrationStarted`, `celebrationDone`.

## Ideas to try

- Add a new dream: write a builder in `builders`, add the dream to
  `backend/app/content/dreams.json` with matching part shares, copy the
  content to the app, rebuild.
- Change the sky colours in `makeSkyTexture()`.
