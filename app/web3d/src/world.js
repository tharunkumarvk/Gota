// world.js - the 3D dream world shown on the Gota home screen.
//
// How it fits into the app:
//   The Flutter app shows this page inside a WebView. Flutter sends the
//   player's progress in with:
//       window.DreamWorld.setState({...})
//   and this page tells Flutter about taps through a channel called
//   "FlutterWorld" (see send() below).
//
// What you see:
//   - a floating island under a twilight sky with stars
//   - the SAFETY BASE: a round pedestal whose ring lights up as safety
//     money fills
//   - the DREAM on top: built piece by piece; unbuilt parts are see-through
//     "ghosts" so you can see what is coming
//   - the DREAM PATH: stepping stones curving towards the dream, with your
//     little avatar standing on the next stone
//   - a celebration with confetti when the dream is complete
//
// Everything is made from simple shapes in code (boxes, cylinders, rings),
// so the app needs no downloaded 3D model files and stays small.

import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';

// ---------------------------------------------------------------- state

// The latest state from Flutter. These defaults show a sample bike.
let state = {
  dreamId: 'bike',
  color: '#ff5a5f',
  progress: 0.0, // 0 to 1: how much of the dream is saved
  safetyProgress: 0.0, // 0 to 1: how full the safety base is
  stones: [], // [{type: 'saving'|'lesson'|'checkpoint'|'safety'|'finale', done: bool}]
  currentIndex: 0, // index of the next stone to do
};

// Tell Flutter something happened. Safe to call when Flutter isn't there
// (for example when you open the page in a normal browser to test it).
function send(message) {
  if (window.FlutterWorld && window.FlutterWorld.postMessage) {
    window.FlutterWorld.postMessage(JSON.stringify(message));
  }
}

// ---------------------------------------------------------------- renderer, scene, camera

const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: false });
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.75)); // kinder to cheap phones
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.1;
document.body.appendChild(renderer.domElement);

const scene = new THREE.Scene();
scene.background = makeSkyTexture();
scene.fog = new THREE.Fog(0x2a1f5c, 18, 42);

const camera = new THREE.PerspectiveCamera(45, window.innerWidth / window.innerHeight, 0.1, 100);
camera.position.set(9, 7.5, 11);

// OrbitControls lets the player drag to spin the world and pinch to zoom.
const controls = new OrbitControls(camera, renderer.domElement);
controls.target.set(0, 1.4, 0);
controls.enableDamping = true;
controls.enablePan = false;
controls.minDistance = 7;
controls.maxDistance = 20;
controls.maxPolarAngle = Math.PI * 0.47; // never look from under the island
controls.autoRotate = true;
controls.autoRotateSpeed = 0.6;

// A vertical gradient painted on a tiny canvas makes a soft twilight sky.
function makeSkyTexture() {
  const canvas = document.createElement('canvas');
  canvas.width = 2;
  canvas.height = 256;
  const ctx = canvas.getContext('2d');
  const gradient = ctx.createLinearGradient(0, 0, 0, 256);
  gradient.addColorStop(0, '#120c33');
  gradient.addColorStop(0.55, '#3b2a7a');
  gradient.addColorStop(1, '#f28fb5');
  ctx.fillStyle = gradient;
  ctx.fillRect(0, 0, 2, 256);
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  return texture;
}

// ---------------------------------------------------------------- lights

scene.add(new THREE.HemisphereLight(0xbcd7ff, 0x3a2a55, 0.9));

const sun = new THREE.DirectionalLight(0xffe2b8, 2.2);
sun.position.set(6, 12, 5);
sun.castShadow = true;
sun.shadow.mapSize.set(1024, 1024);
sun.shadow.camera.left = -12;
sun.shadow.camera.right = 12;
sun.shadow.camera.top = 12;
sun.shadow.camera.bottom = -12;
scene.add(sun);

const dreamGlow = new THREE.PointLight(0xffc857, 0, 8); // turns on as the dream fills
dreamGlow.position.set(0, 3, 0);
scene.add(dreamGlow);

// ---------------------------------------------------------------- materials (shared, so they're created once)

const mat = {
  grass: new THREE.MeshStandardMaterial({ color: 0x5fd38d, roughness: 0.9 }),
  rock: new THREE.MeshStandardMaterial({ color: 0x8a6fbf, roughness: 1 }),
  base: new THREE.MeshStandardMaterial({ color: 0xf4f1ff, roughness: 0.4, metalness: 0.1 }),
  dark: new THREE.MeshStandardMaterial({ color: 0x2b2d42, roughness: 0.6 }),
  metal: new THREE.MeshStandardMaterial({ color: 0xc9d1e0, roughness: 0.25, metalness: 0.9 }),
  glass: new THREE.MeshStandardMaterial({ color: 0x9fd8ff, roughness: 0.05, metalness: 0.1, transparent: true, opacity: 0.6 }),
  screen: new THREE.MeshStandardMaterial({ color: 0x66e0ff, emissive: 0x33aaff, emissiveIntensity: 1.2 }),
  light: new THREE.MeshStandardMaterial({ color: 0xfff3b0, emissive: 0xffe066, emissiveIntensity: 2 }),
  wood: new THREE.MeshStandardMaterial({ color: 0xb07a4f, roughness: 0.8 }),
  pink: new THREE.MeshStandardMaterial({ color: 0xff8fc7, roughness: 0.6 }),
  white: new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.5 }),
  leaf: new THREE.MeshStandardMaterial({ color: 0x2fbf71, roughness: 0.8 }),
  gold: new THREE.MeshStandardMaterial({ color: 0xffc857, emissive: 0xff9f1c, emissiveIntensity: 0.6, metalness: 0.6, roughness: 0.3 }),
  ghost: new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.12, depthWrite: false }),
  stoneTodo: new THREE.MeshStandardMaterial({ color: 0x9aa5c9, roughness: 0.8 }),
  stoneDone: new THREE.MeshStandardMaterial({ color: 0xffd166, emissive: 0xffa600, emissiveIntensity: 0.5, roughness: 0.4 }),
  lesson: new THREE.MeshStandardMaterial({ color: 0x4cc9f0, emissive: 0x1a7fbf, emissiveIntensity: 0.4 }),
  safety: new THREE.MeshStandardMaterial({ color: 0x80ed99, emissive: 0x2a9d5c, emissiveIntensity: 0.4 }),
};
// The dream's own colour (chosen by the player) gets its own material.
const paint = new THREE.MeshStandardMaterial({ color: state.color, roughness: 0.35, metalness: 0.3 });

// Small helper: make a mesh, place it, let it cast and receive shadows.
function mesh(geometry, material, x = 0, y = 0, z = 0) {
  const m = new THREE.Mesh(geometry, material);
  m.position.set(x, y, z);
  m.castShadow = true;
  m.receiveShadow = true;
  return m;
}

// ---------------------------------------------------------------- the island and stars

const island = new THREE.Group();
const top = mesh(new THREE.CylinderGeometry(9, 8.2, 0.8, 64), mat.grass, 0, -0.4, 0);
const under = mesh(new THREE.ConeGeometry(8.2, 5, 64), mat.rock, 0, -3.3, 0);
under.rotation.x = Math.PI; // point the cone downwards
island.add(top, under);
scene.add(island);

// A few trees around the edge make it feel alive.
for (let i = 0; i < 9; i++) {
  const angle = (i / 9) * Math.PI * 2 + 0.4;
  const r = 7.4 + (i % 2) * 0.6;
  const tree = new THREE.Group();
  tree.add(mesh(new THREE.CylinderGeometry(0.12, 0.16, 0.8, 8), mat.wood, 0, 0.4, 0));
  tree.add(mesh(new THREE.ConeGeometry(0.6, 1.4, 10), mat.leaf, 0, 1.4, 0));
  tree.position.set(Math.cos(angle) * r, 0, Math.sin(angle) * r);
  tree.scale.setScalar(0.8 + (i % 3) * 0.2);
  scene.add(tree);
}

// Stars: hundreds of tiny dots on a big sphere around the scene.
{
  const positions = [];
  for (let i = 0; i < 600; i++) {
    const v = new THREE.Vector3().randomDirection().multiplyScalar(45);
    if (v.y > 2) positions.push(v.x, v.y, v.z); // only above the horizon
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
  scene.add(new THREE.Points(geometry, new THREE.PointsMaterial({ color: 0xffffff, size: 0.18, fog: false })));
}

// ---------------------------------------------------------------- the safety base

const SEGMENTS = 12;
const safetyBase = new THREE.Group();
safetyBase.add(mesh(new THREE.CylinderGeometry(2.2, 2.4, 0.5, 48), mat.base, 0, 0.25, 0));
const safetyLights = [];
for (let i = 0; i < SEGMENTS; i++) {
  const angle = (i / SEGMENTS) * Math.PI * 2;
  const segment = mesh(new THREE.BoxGeometry(0.5, 0.18, 0.18), mat.stoneTodo.clone(), Math.cos(angle) * 2.32, 0.3, Math.sin(angle) * 2.32);
  segment.rotation.y = -angle + Math.PI / 2;
  safetyLights.push(segment);
  safetyBase.add(segment);
}
scene.add(safetyBase);

function updateSafetyBase() {
  const lit = Math.round(state.safetyProgress * SEGMENTS);
  safetyLights.forEach((segment, i) => {
    const on = i < lit;
    segment.material.color.set(on ? 0x80ed99 : 0x9aa5c9);
    segment.material.emissive.set(on ? 0x2ecc71 : 0x000000);
    segment.material.emissiveIntensity = on ? 1.2 : 0;
  });
}

// ---------------------------------------------------------------- the dreams
//
// Each builder returns a list of parts. A part is { group, share }: the
// group appears once progress reaches `share` (the same numbers as
// backend/app/content/dreams.json).

const builders = {
  bike() {
    const frame = new THREE.Group();
    const bar = (len, x, y, rz) => {
      const b = mesh(new THREE.CylinderGeometry(0.06, 0.06, len, 10), mat.metal, x, y, 0);
      b.rotation.z = rz;
      return b;
    };
    frame.add(bar(1.4, 0, 1.0, Math.PI / 2), bar(1.0, -0.45, 0.75, 0.6), bar(1.0, 0.5, 0.8, -0.5));
    const wheels = new THREE.Group();
    for (const x of [-0.95, 0.95]) {
      const w = mesh(new THREE.TorusGeometry(0.5, 0.09, 12, 32), mat.dark, x, 0.55, 0);
      const hub = mesh(new THREE.CylinderGeometry(0.08, 0.08, 0.2, 12), mat.metal);
      hub.rotation.x = Math.PI / 2; // turn the hub to point sideways, like an axle
      w.add(hub);
      wheels.add(w);
    }
    const engine = new THREE.Group();
    engine.add(mesh(new THREE.BoxGeometry(0.55, 0.4, 0.35), mat.metal, 0, 0.6, 0));
    const seat = new THREE.Group();
    seat.add(mesh(new THREE.BoxGeometry(0.6, 0.12, 0.3), mat.dark, -0.35, 1.18, 0));
    const lights = new THREE.Group();
    lights.add(mesh(new THREE.SphereGeometry(0.13, 16, 16), mat.light, 1.05, 1.15, 0));
    const tank = new THREE.Group();
    const tankShape = mesh(new THREE.CapsuleGeometry(0.22, 0.45, 6, 12), paint, 0.25, 1.15, 0);
    tankShape.rotation.z = Math.PI / 2; // lay the capsule on its side
    tank.add(tankShape);
    return [
      { group: frame, share: 0.15 },
      { group: wheels, share: 0.35 },
      { group: engine, share: 0.55 },
      { group: seat, share: 0.7 },
      { group: lights, share: 0.85 },
      { group: tank, share: 1.0 },
    ];
  },

  scooter() {
    const body = new THREE.Group();
    body.add(mesh(new THREE.BoxGeometry(1.5, 0.35, 0.5), paint, 0, 0.75, 0));
    body.add(mesh(new THREE.BoxGeometry(0.25, 0.9, 0.45), paint, 0.7, 1.15, 0));
    const wheels = new THREE.Group();
    for (const x of [-0.7, 0.75]) wheels.add(mesh(new THREE.TorusGeometry(0.32, 0.1, 12, 28), mat.dark, x, 0.4, 0));
    const engine = new THREE.Group();
    engine.add(mesh(new THREE.BoxGeometry(0.5, 0.3, 0.45), mat.metal, -0.5, 0.55, 0));
    const seat = new THREE.Group();
    seat.add(mesh(new THREE.BoxGeometry(0.7, 0.15, 0.4), mat.dark, -0.35, 1.0, 0));
    const mirrors = new THREE.Group();
    for (const z of [-0.3, 0.3]) mirrors.add(mesh(new THREE.SphereGeometry(0.09, 12, 12), mat.metal, 0.75, 1.75, z));
    return [
      { group: body, share: 0.2 },
      { group: wheels, share: 0.4 },
      { group: engine, share: 0.6 },
      { group: seat, share: 0.8 },
      { group: mirrors, share: 1.0 },
    ];
  },

  phone() {
    const body = new THREE.Group();
    body.add(mesh(new THREE.BoxGeometry(1.1, 2.1, 0.12), mat.dark, 0, 1.35, 0));
    const screen = new THREE.Group();
    screen.add(mesh(new THREE.BoxGeometry(0.98, 1.95, 0.02), mat.screen, 0, 1.35, 0.07));
    const cameraGroup = new THREE.Group();
    for (const x of [-0.3, -0.1]) {
      const lens = mesh(new THREE.CylinderGeometry(0.07, 0.07, 0.05, 16), mat.glass, x, 2.2, -0.08);
      lens.rotation.x = Math.PI / 2; // face the lens backwards
      cameraGroup.add(lens);
    }
    const phoneCase = new THREE.Group();
    phoneCase.add(mesh(new THREE.BoxGeometry(1.2, 2.2, 0.06), paint, 0, 1.35, -0.08));
    return [
      { group: body, share: 0.25 },
      { group: screen, share: 0.5 },
      { group: cameraGroup, share: 0.75 },
      { group: phoneCase, share: 1.0 },
    ];
  },

  laptop() {
    const base = new THREE.Group();
    base.add(mesh(new THREE.BoxGeometry(1.8, 0.1, 1.2), mat.metal, 0, 0.6, 0.2));
    const keyboard = new THREE.Group();
    keyboard.add(mesh(new THREE.BoxGeometry(1.5, 0.02, 0.6), mat.dark, 0, 0.66, 0.05));
    const screen = new THREE.Group();
    const lid = mesh(new THREE.BoxGeometry(1.8, 1.15, 0.06), mat.metal, 0, 1.15, -0.45);
    lid.rotation.x = -0.25;
    lid.add(mesh(new THREE.BoxGeometry(1.6, 0.95, 0.02), mat.screen, 0, 0, 0.04));
    screen.add(lid);
    const stickers = new THREE.Group();
    for (let i = 0; i < 3; i++) {
      const s = mesh(new THREE.CylinderGeometry(0.12, 0.12, 0.02, 16), i === 1 ? paint : mat.pink, -0.5 + i * 0.45, 1.2, -0.52);
      s.rotation.x = Math.PI / 2 - 0.25;
      stickers.add(s);
    }
    return [
      { group: base, share: 0.25 },
      { group: keyboard, share: 0.5 },
      { group: screen, share: 0.75 },
      { group: stickers, share: 1.0 },
    ];
  },

  trip() {
    const bags = new THREE.Group();
    bags.add(mesh(new THREE.BoxGeometry(0.5, 0.7, 0.3), paint, -1.2, 0.85, 0.9));
    bags.add(mesh(new THREE.BoxGeometry(0.4, 0.5, 0.3), mat.pink, -0.7, 0.75, 1.0));
    const tickets = new THREE.Group();
    tickets.add(mesh(new THREE.BoxGeometry(0.6, 0.02, 0.3), mat.white, -1.0, 1.25, 0.9));
    const plane = new THREE.Group();
    const body = mesh(new THREE.CapsuleGeometry(0.28, 1.8, 8, 16), mat.white, 0, 1.4, -0.2);
    body.rotation.z = Math.PI / 2;
    plane.add(body);
    plane.add(mesh(new THREE.BoxGeometry(0.5, 0.06, 2.4), paint, 0, 1.35, -0.2));
    plane.add(mesh(new THREE.BoxGeometry(0.3, 0.6, 0.06), paint, -1.05, 1.7, -0.2));
    const runway = new THREE.Group();
    for (let i = 0; i < 6; i++) runway.add(mesh(new THREE.SphereGeometry(0.07, 10, 10), mat.light, -1.5 + i * 0.6, 0.6, 0.6));
    return [
      { group: bags, share: 0.25 },
      { group: tickets, share: 0.5 },
      { group: plane, share: 0.75 },
      { group: runway, share: 1.0 },
    ];
  },

  car() {
    const chassis = new THREE.Group();
    chassis.add(mesh(new THREE.BoxGeometry(2.2, 0.15, 1.0), mat.dark, 0, 0.65, 0));
    const wheels = new THREE.Group();
    for (const x of [-0.75, 0.75]) {
      for (const z of [-0.55, 0.55]) {
        const w = mesh(new THREE.CylinderGeometry(0.3, 0.3, 0.2, 20), mat.dark, x, 0.55, z);
        w.rotation.x = Math.PI / 2;
        wheels.add(w);
      }
    }
    const engine = new THREE.Group();
    engine.add(mesh(new THREE.BoxGeometry(0.6, 0.3, 0.9), mat.metal, 0.75, 0.88, 0));
    const doors = new THREE.Group();
    doors.add(mesh(new THREE.BoxGeometry(1.0, 0.35, 1.02), paint, -0.2, 0.9, 0));
    const windows = new THREE.Group();
    windows.add(mesh(new THREE.BoxGeometry(1.0, 0.45, 0.9), mat.glass, -0.25, 1.3, 0));
    const shell = new THREE.Group();
    shell.add(mesh(new THREE.BoxGeometry(0.55, 0.32, 1.02), paint, -0.95, 0.9, 0));
    shell.add(mesh(new THREE.BoxGeometry(0.62, 0.05, 0.92), paint, 0.75, 1.06, 0));
    for (const z of [-0.35, 0.35]) shell.add(mesh(new THREE.SphereGeometry(0.08, 12, 12), mat.light, 1.1, 0.9, z));
    return [
      { group: chassis, share: 0.15 },
      { group: wheels, share: 0.3 },
      { group: engine, share: 0.5 },
      { group: doors, share: 0.65 },
      { group: windows, share: 0.8 },
      { group: shell, share: 1.0 },
    ];
  },

  wedding() {
    const stage = new THREE.Group();
    stage.add(mesh(new THREE.CylinderGeometry(1.6, 1.7, 0.25, 40), mat.white, 0, 0.62, 0));
    const flowers = new THREE.Group();
    for (let i = 0; i < 10; i++) {
      const a = (i / 10) * Math.PI * 2;
      flowers.add(mesh(new THREE.SphereGeometry(0.16, 12, 12), i % 2 ? mat.pink : paint, Math.cos(a) * 1.45, 0.85, Math.sin(a) * 1.45));
    }
    const lights = new THREE.Group();
    const arch = mesh(new THREE.TorusGeometry(1.1, 0.05, 8, 40, Math.PI), mat.gold, 0, 0.75, -0.6);
    lights.add(arch);
    for (let i = 0; i <= 8; i++) {
      const a = (i / 8) * Math.PI;
      lights.add(mesh(new THREE.SphereGeometry(0.07, 10, 10), mat.light, Math.cos(a) * 1.1, 0.75 + Math.sin(a) * 1.1, -0.6));
    }
    const feast = new THREE.Group();
    feast.add(mesh(new THREE.BoxGeometry(1.2, 0.08, 0.5), mat.wood, 0, 1.05, 0.5));
    for (const x of [-0.4, 0, 0.4]) feast.add(mesh(new THREE.CylinderGeometry(0.12, 0.12, 0.03, 16), mat.white, x, 1.1, 0.5));
    const music = new THREE.Group();
    for (const x of [-1.2, 1.2]) music.add(mesh(new THREE.BoxGeometry(0.3, 0.6, 0.3), mat.dark, x, 1.05, -0.2));
    return [
      { group: stage, share: 0.2 },
      { group: flowers, share: 0.4 },
      { group: lights, share: 0.6 },
      { group: feast, share: 0.8 },
      { group: music, share: 1.0 },
    ];
  },

  house() {
    const foundation = new THREE.Group();
    foundation.add(mesh(new THREE.BoxGeometry(2.4, 0.15, 2.0), mat.rock, 0, 0.58, 0));
    const walls = new THREE.Group();
    walls.add(mesh(new THREE.BoxGeometry(2.1, 1.3, 1.7), mat.white, 0, 1.3, 0));
    const roof = new THREE.Group();
    const r = mesh(new THREE.ConeGeometry(1.75, 1.0, 4), mat.wood, 0, 2.45, 0);
    r.rotation.y = Math.PI / 4;
    roof.add(r);
    const doorsWindows = new THREE.Group();
    doorsWindows.add(mesh(new THREE.BoxGeometry(0.45, 0.75, 0.05), mat.wood, 0, 1.0, 0.87));
    for (const x of [-0.65, 0.65]) doorsWindows.add(mesh(new THREE.BoxGeometry(0.4, 0.35, 0.05), mat.screen, x, 1.45, 0.87));
    const paintGroup = new THREE.Group();
    paintGroup.add(mesh(new THREE.BoxGeometry(2.14, 0.15, 1.74), paint, 0, 0.72, 0));
    paintGroup.add(mesh(new THREE.BoxGeometry(2.14, 0.08, 1.74), paint, 0, 1.92, 0));
    const garden = new THREE.Group();
    for (const x of [-1.0, 1.0]) {
      garden.add(mesh(new THREE.CylinderGeometry(0.05, 0.07, 0.3, 8), mat.wood, x, 0.8, 1.2));
      garden.add(mesh(new THREE.SphereGeometry(0.25, 12, 12), mat.leaf, x, 1.05, 1.2));
    }
    return [
      { group: foundation, share: 0.15 },
      { group: walls, share: 0.35 },
      { group: roof, share: 0.55 },
      { group: doorsWindows, share: 0.7 },
      { group: paintGroup, share: 0.85 },
      { group: garden, share: 1.0 },
    ];
  },

  custom() {
    const box = new THREE.Group();
    box.add(mesh(new THREE.BoxGeometry(1.2, 1.2, 1.2), mat.white, 0, 1.1, 0));
    const wrap = new THREE.Group();
    wrap.add(mesh(new THREE.BoxGeometry(1.24, 1.24, 1.24), paint, 0, 1.1, 0));
    const ribbon = new THREE.Group();
    ribbon.add(mesh(new THREE.BoxGeometry(1.28, 1.28, 0.18), mat.gold, 0, 1.1, 0));
    ribbon.add(mesh(new THREE.BoxGeometry(0.18, 1.28, 1.28), mat.gold, 0, 1.1, 0));
    const bow = new THREE.Group();
    for (const s of [-1, 1]) {
      const loop = mesh(new THREE.TorusGeometry(0.22, 0.07, 10, 24), mat.gold, s * 0.2, 1.85, 0);
      loop.rotation.y = Math.PI / 2;
      bow.add(loop);
    }
    return [
      { group: box, share: 0.25 },
      { group: wrap, share: 0.5 },
      { group: ribbon, share: 0.75 },
      { group: bow, share: 1.0 },
    ];
  },
};

let dreamRoot = new THREE.Group(); // holds the current dream on the base
let parts = []; // [{ group, share, built, ghost }]
let builtDreamId = null;
scene.add(dreamRoot);

// Make a see-through copy of a part to show what is coming.
function ghostOf(group) {
  const ghost = group.clone(true);
  ghost.traverse((o) => {
    if (o.isMesh) {
      o.material = mat.ghost;
      o.castShadow = false;
    }
  });
  return ghost;
}

function buildDream() {
  scene.remove(dreamRoot);
  dreamRoot = new THREE.Group();
  const make = builders[state.dreamId] || builders.custom;
  const built = make();

  // Each model was drawn by hand with its own sizes, so we measure it and
  // then shrink it to fit on the base and lift it so it sits on top.
  const model = new THREE.Group();
  built.forEach((p) => model.add(p.group));
  const box = new THREE.Box3().setFromObject(model);
  const size = box.getSize(new THREE.Vector3());
  const fit = Math.min(1, 3.6 / Math.max(size.x, size.z), 3 / size.y);
  model.scale.setScalar(fit);
  model.position.y = 0.5 - box.min.y * fit; // 0.5 is the top of the safety base
  dreamRoot.add(model);

  parts = built.map((p) => {
    const ghost = ghostOf(p.group);
    model.add(ghost);
    p.group.scale.setScalar(0.001);
    return { ...p, ghost, built: false, popT: 0 };
  });
  scene.add(dreamRoot);
  builtDreamId = state.dreamId;
}

function updateDream(animate) {
  paint.color.set(state.color || '#ff5a5f');
  if (builtDreamId !== state.dreamId) buildDream();
  for (const part of parts) {
    const shouldBeBuilt = state.progress + 1e-9 >= part.share;
    if (shouldBeBuilt && !part.built) {
      part.built = true;
      part.ghost.visible = false;
      part.popT = animate ? 0 : 1;
      if (animate) sparkle(worldCenterOf(part.group));
    } else if (!shouldBeBuilt && part.built) {
      part.built = false; // e.g. the player switched dreams or deleted data
      part.ghost.visible = true;
      part.group.scale.setScalar(0.001);
    }
  }
  dreamGlow.intensity = 6 * state.progress;
}

function worldCenterOf(group) {
  const box = new THREE.Box3().setFromObject(group.children.length ? group : dreamRoot);
  return box.getCenter(new THREE.Vector3());
}

// Bouncy "pop" when a part appears: overshoots a little, then settles.
function easeOutBack(t) {
  const c1 = 1.70158;
  const c3 = c1 + 1;
  return 1 + c3 * Math.pow(t - 1, 3) + c1 * Math.pow(t - 1, 2);
}

// ---------------------------------------------------------------- the dream path

const pathGroup = new THREE.Group();
scene.add(pathGroup);

// A curve from the island's edge, around, to the foot of the safety base.
const pathCurve = new THREE.CatmullRomCurve3([
  new THREE.Vector3(6.5, 0.05, 4.5),
  new THREE.Vector3(2.5, 0.05, 6.8),
  new THREE.Vector3(-2.8, 0.05, 6.0),
  new THREE.Vector3(-5.6, 0.05, 2.0),
  new THREE.Vector3(-4.8, 0.05, -2.6),
  new THREE.Vector3(-2.6, 0.05, -3.4),
]);
const WINDOW_BEFORE = 3;
const WINDOW_AFTER = 9;

const avatar = makeAvatar();
scene.add(avatar);
let stoneMeshes = []; // for tap detection: [{ mesh, index }]
let currentStonePos = new THREE.Vector3(6.5, 0, 4.5);

function makeAvatar() {
  const g = new THREE.Group();
  g.add(mesh(new THREE.CapsuleGeometry(0.22, 0.4, 6, 12), mat.white, 0, 0.55, 0));
  g.add(mesh(new THREE.SphereGeometry(0.2, 16, 16), mat.white, 0, 1.05, 0));
  const eyeMat = mat.dark;
  for (const x of [-0.07, 0.07]) g.add(mesh(new THREE.SphereGeometry(0.035, 8, 8), eyeMat, x, 1.08, 0.18));
  g.add(mesh(new THREE.ConeGeometry(0.22, 0.25, 16), paint, 0, 1.3, 0)); // a party hat in the dream colour
  return g;
}

function stoneGeometry(type) {
  if (type === 'finale') return new THREE.OctahedronGeometry(0.45);
  if (type === 'checkpoint') return new THREE.BoxGeometry(0.6, 0.4, 0.45);
  return new THREE.CylinderGeometry(0.45, 0.5, 0.18, 24);
}

function stoneMaterial(stone, index) {
  if (stone.done) return mat.stoneDone;
  if (stone.type === 'lesson') return mat.lesson;
  if (stone.type === 'safety') return mat.safety;
  if (stone.type === 'finale' || stone.type === 'checkpoint') return mat.gold;
  return mat.stoneTodo;
}

function updatePath() {
  scene.remove(pathGroup);
  pathGroup.clear();
  stoneMeshes = [];
  const stones = state.stones || [];
  if (stones.length === 0) {
    scene.add(pathGroup);
    return;
  }
  const first = Math.max(0, state.currentIndex - WINDOW_BEFORE);
  const last = Math.min(stones.length - 1, state.currentIndex + WINDOW_AFTER);
  const count = last - first + 1;
  for (let i = first; i <= last; i++) {
    const t = count === 1 ? 1 : (i - first) / (count - 1);
    const pos = pathCurve.getPointAt(t);
    const stone = stones[i];
    const m = mesh(stoneGeometry(stone.type), stoneMaterial(stone, i), pos.x, 0.12, pos.z);
    m.userData = { index: i, type: stone.type, current: i === state.currentIndex };
    if (stone.type === 'lesson' && !stone.done) {
      // a little book on lesson stones
      m.add(mesh(new THREE.BoxGeometry(0.3, 0.06, 0.22), mat.white, 0, 0.13, 0));
    }
    pathGroup.add(m);
    stoneMeshes.push(m);
    if (i === state.currentIndex) currentStonePos = pos.clone();
  }
  // If every stone is done, the avatar stands at the dream.
  if (state.currentIndex >= stones.length) currentStonePos = new THREE.Vector3(-2.6, 0, -3.4);
  scene.add(pathGroup);
}

// ---------------------------------------------------------------- sparkles and confetti

const particles = []; // { points, velocities, life }

function burst(origin, count, colors, speed, life, size, gravity) {
  const positions = new Float32Array(count * 3);
  const colorArray = new Float32Array(count * 3);
  const velocities = [];
  const color = new THREE.Color();
  for (let i = 0; i < count; i++) {
    positions.set([origin.x, origin.y, origin.z], i * 3);
    color.set(colors[i % colors.length]);
    colorArray.set([color.r, color.g, color.b], i * 3);
    velocities.push(new THREE.Vector3().randomDirection().multiplyScalar(speed * (0.4 + Math.random())));
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.BufferAttribute(positions, 3));
  geometry.setAttribute('color', new THREE.BufferAttribute(colorArray, 3));
  const points = new THREE.Points(
    geometry,
    new THREE.PointsMaterial({ size, vertexColors: true, transparent: true, depthWrite: false })
  );
  scene.add(points);
  particles.push({ points, velocities, life, maxLife: life, gravity });
}

function sparkle(origin) {
  burst(origin, 60, ['#fff3b0', '#ffd166', '#ffffff'], 2.2, 1.2, 0.12, 1.5);
}

function confetti() {
  const colors = ['#ff5a5f', '#ffd166', '#06d6a0', '#118ab2', '#ef476f', '#ffffff'];
  for (let k = 0; k < 4; k++) {
    burst(new THREE.Vector3((Math.random() - 0.5) * 4, 4 + k, (Math.random() - 0.5) * 4), 160, colors, 4, 3.5, 0.16, 3);
  }
}

function updateParticles(dt) {
  for (let i = particles.length - 1; i >= 0; i--) {
    const p = particles[i];
    p.life -= dt;
    const pos = p.points.geometry.attributes.position;
    for (let j = 0; j < p.velocities.length; j++) {
      const v = p.velocities[j];
      v.y -= p.gravity * dt;
      pos.array[j * 3] += v.x * dt;
      pos.array[j * 3 + 1] += v.y * dt;
      pos.array[j * 3 + 2] += v.z * dt;
    }
    pos.needsUpdate = true;
    p.points.material.opacity = Math.max(p.life / p.maxLife, 0);
    if (p.life <= 0) {
      scene.remove(p.points);
      p.points.geometry.dispose();
      p.points.material.dispose();
      particles.splice(i, 1);
    }
  }
}

// ---------------------------------------------------------------- the celebration

let celebrateT = -1; // -1 = not celebrating; otherwise seconds since it started

function celebrate() {
  celebrateT = 0;
  controls.autoRotateSpeed = 3;
  confetti();
  send({ type: 'celebrationStarted' });
}

// Each dream "comes alive" in its own way during the celebration.
function animateCelebration(t) {
  const id = builtDreamId;
  if (['bike', 'scooter', 'car'].includes(id)) {
    // drive a lap around the base
    const a = t * 1.6;
    dreamRoot.position.set(Math.sin(a) * 3.2, 0, Math.cos(a) * 3.2 - 3.2 * Math.cos(0));
    dreamRoot.rotation.y = a + Math.PI / 2;
  } else if (id === 'trip') {
    // the plane lifts off
    dreamRoot.position.y = Math.max(0, (t - 0.8) * 1.4);
    dreamRoot.rotation.z = Math.min(0.35, Math.max(0, t - 0.8) * 0.3);
  } else {
    // spin and hop
    dreamRoot.rotation.y = t * 3;
    dreamRoot.position.y = Math.abs(Math.sin(t * 5)) * 0.4;
  }
}

function endCelebration() {
  celebrateT = -1;
  controls.autoRotateSpeed = 0.6;
  dreamRoot.position.set(0, 0, 0);
  dreamRoot.rotation.set(0, 0, 0);
  send({ type: 'celebrationDone' });
}

// ---------------------------------------------------------------- taps

const raycaster = new THREE.Raycaster();
const pointer = new THREE.Vector2();
let downAt = null;

renderer.domElement.addEventListener('pointerdown', (e) => {
  downAt = { x: e.clientX, y: e.clientY };
});
renderer.domElement.addEventListener('pointerup', (e) => {
  if (!downAt) return;
  const moved = Math.hypot(e.clientX - downAt.x, e.clientY - downAt.y);
  downAt = null;
  if (moved > 8) return; // that was a drag to spin, not a tap
  pointer.x = (e.clientX / window.innerWidth) * 2 - 1;
  pointer.y = -(e.clientY / window.innerHeight) * 2 + 1;
  raycaster.setFromCamera(pointer, camera);
  const hit = raycaster.intersectObjects(stoneMeshes, false)[0];
  if (hit) {
    send({ type: 'stoneTap', index: hit.object.userData.index, stoneType: hit.object.userData.type });
  } else if (raycaster.intersectObjects(dreamRoot.children, true).length) {
    send({ type: 'dreamTap' });
  }
});

// ---------------------------------------------------------------- the loop

const clock = new THREE.Clock();

function frame() {
  const dt = Math.min(clock.getDelta(), 0.05); // avoid big jumps after a pause
  const time = clock.elapsedTime;

  // pop-in animation for newly built parts
  for (const part of parts) {
    if (part.built && part.popT < 1) {
      part.popT = Math.min(part.popT + dt * 1.8, 1);
      part.group.scale.setScalar(Math.max(easeOutBack(part.popT), 0.001));
    } else if (part.built) {
      part.group.scale.setScalar(1);
    }
  }

  // the current stone gently pulses; the finale star spins
  for (const m of stoneMeshes) {
    if (m.userData.current) m.scale.setScalar(1 + Math.sin(time * 4) * 0.08);
    if (m.userData.type === 'finale') m.rotation.y = time;
  }

  // the avatar walks smoothly to the current stone and bobs
  avatar.position.lerp(new THREE.Vector3(currentStonePos.x, 0.2 + Math.abs(Math.sin(time * 3)) * 0.12, currentStonePos.z), Math.min(dt * 3, 1));
  avatar.lookAt(0, avatar.position.y, 0);

  if (celebrateT >= 0) {
    celebrateT += dt;
    animateCelebration(celebrateT);
    if (celebrateT > 4.5) endCelebration();
  } else {
    dreamRoot.rotation.y = Math.sin(time * 0.3) * 0.25; // a slow showroom turn
  }

  updateParticles(dt);
  controls.update();
  renderer.render(scene, camera);
  requestAnimationFrame(frame);
}

window.addEventListener('resize', () => {
  camera.aspect = window.innerWidth / window.innerHeight;
  camera.updateProjectionMatrix();
  renderer.setSize(window.innerWidth, window.innerHeight);
});

// ---------------------------------------------------------------- the API Flutter calls

window.DreamWorld = {
  setState(next) {
    const animate = builtDreamId === next.dreamId; // no sparkles on first load or dream switch
    state = { ...state, ...next };
    updateSafetyBase();
    updateDream(animate);
    updatePath();
  },
  celebrate,
};

// First draw with the sample state, then tell Flutter we're ready.
updateSafetyBase();
updateDream(false);
updatePath();
frame();
send({ type: 'ready' });
