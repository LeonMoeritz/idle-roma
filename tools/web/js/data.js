/* Balance shared by every city, and the list of cities. Each city file adds itself to CITIES. */

/* Reaching one of these levels moves an attraction to its next look and earns a star. */
const STAGE_LEVELS = [1, 10, 25, 50, 100];
const STAGE_MULT = [1, 2, 2, 3, 3];         // income multiplier earned on entering each stage
const LATE_STEP = 50;                        // after level 100: another x2 every 50 levels
const GROUP = [0, 6, 9, 12, 16, 20];         // visitors per tour, by stage
const STAR_BONUS = 0.02;                     // every star in another city adds this much income here

const FESTA = { gems: 10, seconds: 300, max: 1800, mult: 2 };
const OFFLINE = { rate: 0.1, hours: 8, min: 60 };
const QUEUE_LINES = ['Are we close?', 'Worth it.', 'Long queue!', 'I can see it!'];

/* The city on screen. useCity() swaps all of these at once. */
const CITIES = [];
let CITY = null, LANDMARKS = [], PROJECTS = [], QUESTS = [], BY_ID = {}, STAGE_NAMES = [], TRAFFIC = {};
const cityOf = (id) => CITIES.find((c) => c.id === id);
function useCity(id) {
  CITY = cityOf(id) || CITIES[0]; LANDMARKS = CITY.landmarks; PROJECTS = CITY.projects; QUESTS = CITY.quests; STAGE_NAMES = CITY.stages; TRAFFIC = CITY.traffic;
  BY_ID = Object.fromEntries(LANDMARKS.map((l) => [l.id, l])); usePlan(CITY.plan());
}

/* Prices for a city with five attractions, cheapest first. */
const LADDER = [
  { unlock: 0, cost: 8, growth: 1.11, income: 3, time: 3, guide: 2000 },
  { unlock: 700, cost: 240, growth: 1.11, income: 44, time: 5, guide: 3.4e4 },
  { unlock: 4e4, cost: 8000, growth: 1.115, income: 840, time: 9, guide: 1.1e6 },
  { unlock: 2.4e6, cost: 4e5, growth: 1.12, income: 23e3, time: 15, guide: 6e7 },
  { unlock: 3e8, cost: 3.4e7, growth: 1.125, income: 1.25e6, time: 26, guide: 7e9 }
];
const onLadder = (list) => list.map((l, i) => Object.assign({}, LADDER[i], l));

/* City projects: each adds something to the map. The bus service is of use by itself and has mult 1, the others raise all income of the city. */
const STREET_PROJECTS = { signals: ['Traffic lights', 'Lights guide cars and people at every junction.'], bus: ['Bus service', 'Buses bring guests to stops at every sight.'] };   // the same words everywhere
/* What fills the streets of a city whose theme builds it in layers (T.layers, tools/web/js/world.js), each after the project it follows in the shop */
const STREET_LAYERS = [{ id: 'market', after: 'gelato', cost: 3000, mult: 1.03, icon: 'bag' }, { id: 'greens', after: 'bus', cost: 9000, mult: 1.03, icon: 'spring' }, { id: 'lanterns', after: 'lights', cost: 2e5, mult: 1.04, icon: 'festa' }, { id: 'bustle', after: 'signals', cost: 1e6, mult: 1.04, icon: 'cash' }, { id: 'neon', after: 'vespa', cost: 5e6, mult: 1.06, icon: 'sign_arc' }];
const makeProjects = (t) => [
  { id: 'gelato', cost: 2500, mult: 1.25, icon: 'gelato' }, { id: 'bus', cost: 5000, mult: 1, icon: 'bus' }, { id: 'lights', cost: 1.5e5, mult: 1.3, icon: 'lamp' }, { id: 'signals', cost: 8e5, mult: 1.2, icon: 'signal' }, { id: 'vespa', cost: 4e6, mult: 1.4, icon: 'vespa' },
  { id: 'metro', cost: 1.5e8, mult: 1.4, icon: 'train' }, { id: 'boats', cost: 2.5e9, mult: 1.75, icon: 'boat' }, { id: 'balloon', cost: 4e10, mult: 2, icon: 'balloon' }
].flatMap((p) => [p, ...STREET_LAYERS.filter((q) => q.after === p.id)]).filter((p) => t[p.id] !== null && (!p.after || t[p.id]) && (p.id !== 'metro' || t.metro)).map((p) => Object.assign(p, { name: (t[p.id] || STREET_PROJECTS[p.id])[0], text: (t[p.id] || STREET_PROJECTS[p.id])[1] }));

/* City services: one of each in every city (stations, vehicles and incidents are in services.js). */
const SERVICES = [
  { id: 'fire', name: 'Fire brigade', cost: 1500, event: 'House on fire', going: 'The fire engine is on its way', busy: 'Putting out the fire' },
  { id: 'police', name: 'Police', cost: 1200, event: 'Thief on the run', going: 'The police car is on its way', busy: 'Caught' },
  { id: 'medic', name: 'Hospital', cost: 1800, event: 'Sick visitor', going: 'The ambulance is on its way', busy: 'The medic is helping' },
  { id: 'clean', name: 'Cleaning service', cost: 900, event: 'Pile of garbage', going: 'The garbage truck is on its way', busy: 'Loading the bags' }
];
/* Every level makes the vehicle 6% faster and the job 7% shorter; some add a gem per call, some a bigger station. */
const SERVICE = { max: 10, growth: 5.5, looks: [1, 4, 8], gems: (lv) => 1 + Math.floor(lv / 2.5) };

/* The clock: a day takes 12 minutes, so an hour takes 30 seconds. BUSY = how many visitors come, by hour; about 1 on average. */
const DAY = { seconds: 720, hour: 30 };
const BUSY = [0.65, 0.6, 0.55, 0.55, 0.55, 0.6, 0.7, 0.9, 1.1, 1.3, 1.4, 1.45, 1.45, 1.45, 1.45, 1.5, 1.5, 1.5, 1.4, 1.3, 1.15, 1.05, 0.9, 0.75];
const clockText = (h) => `${Math.floor(h) % 24}:00`;

/* Goals run in order, three at a time. This is the usual run for a five-attraction city. */
function makeGoals(list, projects, vip, best) {
  const [a, b, c, d, e] = list, up = (l, n, gems) => ({ text: `Raise ${l.the} to level ${n}`, gems, at: (g) => [g.lv(l.id), n] }), open = (l, gems) => ({ text: `Open ${l.the}`, gems, at: (g) => [g.lv(l.id) ? 1 : 0, 1] });
  return [up(a, 10, 5), open(b, 5), { text: `Build: ${projects[0].name}`, gems: 5, at: (g) => [g.s.projects.gelato ? 1 : 0, 1] }, { text: 'Hire a tour guide', gems: 5, at: (g) => [Object.keys(g.s.guides).length, 1] }, up(a, 25, 8), open(c, 8),
    { text: `Greet ${vip}`, gems: 8, at: (g) => [g.s.vips, 1] }, up(b, 25, 8), open(d, 10), { text: 'Finish 4 city projects', gems: 15, at: (g) => [Object.keys(g.s.projects).length, 4] }, open(e, 15), up(a, 100, 15), up(c, 50, 20), up(e, 50, 25),
    { text: `Make 3 attractions ${best}`, gems: 40, at: (g) => [LANDMARKS.filter((l) => g.lv(l.id) >= 100).length, 3] }, up(e, 100, 60)];
}

/* Where a site's front, its queue and its road node are: see the Rome file for a worked example. */
const toWorld = (l, x, z) => [l.x + Math.cos(l.ry) * x + Math.sin(l.ry) * z, l.z - Math.sin(l.ry) * x + Math.cos(l.ry) * z];
