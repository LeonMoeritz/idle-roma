/* Game state and all the maths. No rendering in here. */
const SAVE_KEY = 'roma-idle-v1';
const SHARED = ['gems', 'festa', 'muted', 'seen', 'day'];   // the same in every city; coins stay local

const stageOf = (level) => STAGE_LEVELS.filter((v) => level >= v).length;
const nextStageLevel = (level) => STAGE_LEVELS.find((v) => v > level) || (Math.floor(level / LATE_STEP) + 1) * LATE_STEP;

const UNITS = ['', 'K', 'M', 'B', 'T', 'aa', 'ab', 'ac', 'ad', 'ae', 'af', 'ag', 'ah', 'ai', 'aj', 'ak'];
function fmt(n) {
  if (n < 1000) return n < 10 && n % 1 > 0.05 ? n.toFixed(1) : String(Math.floor(n));
  const u = Math.min(UNITS.length - 1, Math.floor(Math.log10(n) / 3 + 1e-9)), v = n / Math.pow(1000, u);
  return (v >= 100 ? Math.floor(v) : v >= 10 ? Math.floor(v * 10) / 10 : Math.floor(v * 100) / 100) + UNITS[u];
}
function fmtTime(s) {
  s = Math.ceil(s); const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60;
  return h ? `${h}h ${m}m` : m ? `${m}m ${String(s % 60).padStart(2, '0')}s` : `${s}s`;
}

const Game = {
  /* w = the whole save, s = the city on screen (shared values read and write through to w) */
  w: null, s: null, tours: {}, away: null, _on: {},
  on(ev, fn) { (this._on[ev] = this._on[ev] || []).push(fn); },
  emit(ev, ...a) { (this._on[ev] || []).forEach((f) => f(...a)); },

  freshCity: (c) => ({ coins: 20, total: 0, levels: { [c.landmarks[0].id]: 1 }, guides: {}, projects: {}, services: {}, calls: 0, quests: {}, vips: 0, last: Date.now() }),
  freshWorld: () => ({ v: 2, city: 'rome', gems: 15, festa: 0, muted: false, seen: false, openAll: false, day: 9 * DAY.hour, cities: {} }),
  load(snapshot) {
    let d = snapshot;
    if (!d) { try { d = JSON.parse(localStorage.getItem(SAVE_KEY)); } catch (e) { d = null; } }
    /* saves from before the world map held Rome only */
    if (d && d.v === 1) { const { coins, total, levels, guides, projects, quests, vips, last, gems, festa, muted, seen } = d; d = { v: 2, city: 'rome', gems, festa, muted, seen, cities: { rome: { coins, total, levels, guides, projects, quests, vips, last } } }; }
    this.w = Object.assign(this.freshWorld(), d && d.v === 2 ? d : null); if (!cityOf(this.w.city)) this.w.city = 'rome';
    this.enter(this.w.city);
  },
  /* Make a city the current one. It is created on the first visit; after that it pays out for the time away. */
  enter(id, travelling) {
    useCity(id); this.w.city = CITY.id; const s = this.s = this.w.cities[CITY.id] = Object.assign(this.freshCity(CITY), this.w.cities[CITY.id]);
    for (const k of SHARED) Object.defineProperty(s, k, { configurable: true, enumerable: false, get: () => this.w[k], set: (v) => { this.w[k] = v; } });
    this.tours = {}; this.away = null; this.welcomeBack(travelling);
  },
  travel(id) { this.s.last = Date.now(); this.enter(id, true); this.save(); },
  save() { this.s.last = Date.now(); try { localStorage.setItem(SAVE_KEY, JSON.stringify(this.w)); } catch (e) { /* private mode: play on without saving */ } },
  reset() { this.w = this.freshWorld(); this.enter('rome'); this.save(); this.emit('reset'); },

  /* ---- the world: each stage an attraction reaches is a star; stars open cities and raise income in the others ---- */
  starsIn(c) { const s = this.w.cities[c.id]; return s ? c.landmarks.reduce((n, l) => n + stageOf(s.levels[l.id] || 0), 0) : 0; },
  stars() { return CITIES.reduce((n, c) => n + this.starsIn(c), 0); },
  isOpen(c) { return this.w.openAll || !!this.w.cities[c.id] || this.stars() >= c.stars; },
  fame(c = CITY) { return 1 + STAR_BONUS * (this.stars() - this.starsIn(c)); },
  incomeIn(c) { const s = this.w.cities[c.id]; if (!s) return 0; const m = c.projects.reduce((a, p) => s.projects[p.id] ? a * p.mult : a, 1) * this.fame(c); return c.landmarks.reduce((t, l) => { const lv = s.levels[l.id] || 0; return t + (lv ? l.income * lv * this.levelMult(lv) * m * this.dayShare(l) / (l.time / (s.guides[l.id] ? 2 : 1)) : 0); }, 0); },
  waitingIn(c) { const s = this.w.cities[c.id]; if (!s || c === CITY) return 0; return this.incomeIn(c) * Math.min((Date.now() - s.last) / 1000, OFFLINE.hours * 3600) * OFFLINE.rate; },

  /* ---- time of day ---- */
  hour() { return this.w.day / DAY.hour; },
  busy(h = this.hour()) { const i = Math.floor(h), a = BUSY[i % 24], b = BUSY[(i + 1) % 24]; return Math.round((a + (b - a) * (h - i)) * 20) / 20; },
  isOpenAt(l, h = this.hour()) { return !l.hours || (h >= l.hours[0] && h < l.hours[1]); },
  /* income over a whole day, opening hours included, compared with an average hour */
  dayShare(l) { let t = 0; for (let h = 0.5; h < 24; h++) if (this.isOpenAt(l, h)) t += this.busy(h); return t / 24; },

  lv(id) { return this.s.levels[id] || 0; },
  stage(id) { return stageOf(this.lv(id)); },
  levelMult(level) {
    let m = 1; STAGE_LEVELS.forEach((v, i) => { if (level >= v) m *= STAGE_MULT[i]; });
    return m * Math.pow(2, Math.max(0, Math.floor((level - 100) / LATE_STEP)));
  },
  cityMult() { return PROJECTS.reduce((m, p) => this.s.projects[p.id] ? m * p.mult : m, 1) * this.fame() * (this.s.festa > 0 ? FESTA.mult : 1); },
  payout(l, level = this.lv(l.id)) { return l.income * level * this.levelMult(level) * this.cityMult() * this.busy(); },
  tourTime(l) { return l.time / (this.s.guides[l.id] ? 2 : 1); },
  rate(l) { return this.lv(l.id) && this.isOpenAt(l) ? this.payout(l) / this.tourTime(l) : 0; },
  perSec() { return LANDMARKS.reduce((t, l) => t + this.rate(l), 0); },

  cost(l, n = 1) { const g = l.growth; return l.cost * Math.pow(g, this.lv(l.id) - 1) * (Math.pow(g, n) - 1) / (g - 1); },
  canBuy(l) { const g = l.growth, c = l.cost * Math.pow(g, this.lv(l.id) - 1); return Math.max(0, Math.floor(Math.log(this.s.coins * (g - 1) / c + 1) / Math.log(g) + 1e-9)); },
  amount(l, mode) { return mode === 'next' ? nextStageLevel(this.lv(l.id)) - this.lv(l.id) : mode === 'max' ? Math.max(1, this.canBuy(l)) : mode; },

  spend(c) { if (this.s.coins < c * (1 - 1e-9)) return false; this.s.coins = Math.max(0, this.s.coins - c); return true; },
  upgrade(l, mode) {
    const n = this.amount(l, mode), before = this.stage(l.id);
    if (!this.lv(l.id) || !this.spend(this.cost(l, n))) return false;
    this.s.levels[l.id] += n;
    const after = this.stage(l.id);
    this.emit('upgrade', l, n); if (after > before) this.emit('stage', l, after);
    return true;
  },
  unlock(l) {
    if (this.lv(l.id) || !this.spend(l.unlock)) return false;
    this.s.levels[l.id] = 1; this.emit('unlock', l); return true;
  },
  hire(l) {
    if (this.s.guides[l.id] || !this.lv(l.id) || !this.spend(l.guide)) return false;
    this.s.guides[l.id] = 1; this.emit('hire', l); return true;
  },
  build(p) {
    if (this.s.projects[p.id] || !this.spend(p.cost)) return false;
    this.s.projects[p.id] = 1; this.emit('project', p); return true;
  },
  /* ---- city services ---- */
  service(id) { return this.s.services[id] || 1; },
  serviceLook(id) { return SERVICE.looks.filter((v) => this.service(id) >= v).length; },
  serviceCost(v) { return v.cost * Math.pow(SERVICE.growth, this.service(v.id) - 1); },
  improve(v) {
    if (this.service(v.id) >= SERVICE.max || !this.spend(this.serviceCost(v))) return false;
    this.s.services[v.id] = this.service(v.id) + 1; this.emit('service', v); return true;
  },
  /* An incident has been dealt with. */
  solved(id) { const g = SERVICE.gems(this.service(id)); this.s.gems += g; this.s.calls++; return g; },
  startFesta() {
    if (this.s.gems < FESTA.gems || this.s.festa + FESTA.seconds > FESTA.max + 1) return false;
    this.s.gems -= FESTA.gems; this.s.festa += FESTA.seconds; this.emit('festa'); return true;
  },
  vipReward() { const c = Math.max(50, this.incomeIn(CITY) * 90); this.earn(c); this.s.gems += 3; this.s.vips++; return c; },
  earn(c) { this.s.coins += c; this.s.total += c; },

  openQuests() { const out = []; for (let i = 0; i < QUESTS.length && out.length < 3; i++) if (!this.s.quests[i]) { const [have, want] = QUESTS[i].at(this); out.push({ i, q: QUESTS[i], have: Math.min(have, want), want, done: have >= want }); } return out; },
  claim(i) { const [a, b] = QUESTS[i].at(this); if (this.s.quests[i] || a < b) return 0; this.s.quests[i] = 1; this.s.gems += QUESTS[i].gems; this.emit('claim', i); return QUESTS[i].gems; },

  tick(dt) {
    this.w.day = (this.w.day + dt) % DAY.seconds;
    for (const l of LANDMARKS) {
      if (!this.lv(l.id) || !this.isOpenAt(l)) continue;
      const T = this.tourTime(l), p = (this.tours[l.id] || 0) + dt / T, n = Math.floor(p);
      this.tours[l.id] = p - n;
      if (n > 0) { const c = this.payout(l) * n; this.earn(c); this.emit('pay', l, c); }
    }
    if (this.s.festa > 0) { this.s.festa = Math.max(0, this.s.festa - dt); if (!this.s.festa) this.emit('festaEnd'); }
  },
  /* Time away from a city, or with the page closed or asleep, pays out at a reduced rate. */
  welcomeBack(travelling) {
    const gap = Math.max(0, (Date.now() - this.s.last) / 1000); this.s.last = Date.now(); if (!travelling) this.w.day = (this.w.day + gap) % DAY.seconds;
    if (gap < (travelling ? 1 : OFFLINE.min) || !this.s.seen) return;
    if (!travelling) this.s.festa = Math.max(0, this.s.festa - gap);   // the party clock already ran in the other city
    const t = Math.min(gap, OFFLINE.hours * 3600), coins = this.incomeIn(CITY) * t * OFFLINE.rate;
    if (coins > 0) { this.earn(coins); this.away = { t: gap, coins }; this.emit('away', this.away); }
  }
};
