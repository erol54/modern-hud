const ICONS = {
    health: '<path d="M12 20s-7-4.4-9-8.6C1.6 8.3 3.4 5 6.6 5c2 0 3.4 1.1 5.4 3.1C14 6.1 15.4 5 17.4 5c3.2 0 5 3.3 3.6 6.4C19 15.6 12 20 12 20z"/>',
    armor: '<path d="M12 2.5l7.5 2.8v5.9c0 4.8-3.2 8.9-7.5 10.3-4.3-1.4-7.5-5.5-7.5-10.3V5.3L12 2.5z"/>',
    hunger: '<path d="M4 11a8 6.5 0 0 1 16 0zM3 14.5h18M4.5 18h15"/>',
    thirst: '<path d="M12 3s6 6.4 6 11a6 6 0 0 1-12 0c0-4.6 6-11 6-11z"/>',
    stress: '<path d="M13 2L4.5 13.5H11L10 22l8.5-11.5H12L13 2z"/>',
    oxygen: '<circle cx="8" cy="15" r="4"/><circle cx="16" cy="7.5" r="3"/><circle cx="17.5" cy="17" r="2"/>',
    voice: '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21"/>',
};

const STATS = [
    { id: 'health', color: '#f43f5e' },
    { id: 'armor',  color: '#3b82f6' },
    { id: 'hunger', color: '#f59e0b' },
    { id: 'thirst', color: '#22d3ee' },
    { id: 'stress', color: '#a855f7' },
    { id: 'oxygen', color: '#93c5fd' },
    { id: 'voice',  color: '#e5e7eb' },
];

const LOW_WARN = ['health', 'hunger', 'thirst', 'oxygen'];
const R = 17.5;
const CIRC = 2 * Math.PI * R;

let cfg = {
    show: { health: true, armor: true, hunger: true, thirst: true, stress: true, oxygen: true, voice: true, compass: true },
    unit: 'kmh',
    low: 20,
    hideArmor: true,
    hideStress: true,
};

const $ = (id) => document.getElementById(id);
const hud = $('hud');
const statEls = {};

// ---------- Halkalari olustur ----------
function buildStats() {
    const wrap = $('status');
    wrap.innerHTML = '';
    for (const s of STATS) {
        const el = document.createElement('div');
        el.className = 'stat';
        el.style.setProperty('--c', s.color);
        el.innerHTML = `
            <svg class="ring" viewBox="0 0 40 40">
                <circle class="bg" cx="20" cy="20" r="${R}"/>
                <circle class="fg" cx="20" cy="20" r="${R}"
                    stroke-dasharray="${CIRC}" stroke-dashoffset="0"/>
            </svg>
            <svg class="icon" viewBox="0 0 24 24">${ICONS[s.id]}</svg>`;
        wrap.appendChild(el);
        statEls[s.id] = { el, fg: el.querySelector('.fg') };
    }
}

function setStat(id, value, visible) {
    const s = statEls[id];
    if (!s) return;
    const v = Math.max(0, Math.min(100, value || 0));
    s.el.classList.toggle('off', !visible);
    s.fg.style.strokeDashoffset = CIRC * (1 - v / 100);
    s.el.classList.toggle('low', LOW_WARN.includes(id) && visible && v <= cfg.low);
}

// ---------- Pusula ----------
const PX_PER_DEG = 2.6;
const COMPASS_W = 280;
const DIRS = { 0: 'K', 45: 'KD', 90: 'D', 135: 'GD', 180: 'G', 225: 'GB', 270: 'B', 315: 'KB' };
let lastHeading = null;

function buildCompass() {
    const tape = $('tape');
    for (let d = -180; d <= 540; d += 15) {
        const norm = ((d % 360) + 360) % 360;
        const m = document.createElement('div');
        m.className = 'mark';
        m.style.left = `${(d + 180) * PX_PER_DEG}px`;
        if (DIRS[norm] !== undefined) {
            const main = norm % 90 === 0;
            m.innerHTML = `<span class="label${main ? ' main' : ''}${norm === 0 ? ' north' : ''}">${DIRS[norm]}</span>`;
        } else {
            m.innerHTML = '<span class="tick"></span>';
        }
        tape.appendChild(m);
    }
}

function setHeading(h) {
    const tape = $('tape');
    const x = COMPASS_W / 2 - (h + 180) * PX_PER_DEG;
    // 359 -> 0 gecisinde geriye dogru kaymasin
    if (lastHeading !== null && Math.abs(h - lastHeading) > 180) {
        tape.style.transition = 'none';
        tape.style.transform = `translateX(${x}px)`;
        void tape.offsetWidth;
        tape.style.transition = '';
    } else {
        tape.style.transform = `translateX(${x}px)`;
    }
    lastHeading = h;
}

// ---------- Arac ----------
function setSpeed(speed) {
    const str = String(Math.max(0, Math.min(999, speed))).padStart(3, '0');
    const firstNonZero = str.search(/[1-9]/);
    const lead = firstNonZero === -1 ? 2 : firstNonZero;
    $('speed').innerHTML = `<span class="zero">${str.slice(0, lead)}</span>${str.slice(lead)}`;
}

function update(d) {
    hud.classList.toggle('hidden', !d.visible);
    hud.classList.toggle('in-vehicle', !!d.inVehicle);

    const sh = cfg.show;
    setStat('health', d.health, sh.health);
    setStat('armor', d.armor, sh.armor && !(cfg.hideArmor && d.armor <= 0));
    setStat('hunger', d.hunger, sh.hunger);
    setStat('thirst', d.thirst, sh.thirst);
    setStat('stress', d.stress, sh.stress && !(cfg.hideStress && d.stress <= 0));
    setStat('oxygen', d.oxygen, sh.oxygen && d.underwater);
    setStat('voice', d.voice, sh.voice);
    statEls.voice.el.classList.toggle('talking', !!d.talking);

    $('compass-wrap').style.display = sh.compass ? '' : 'none';
    if (sh.compass) {
        setHeading(d.heading || 0);
        $('street').textContent = d.street || '—';
        $('zone').textContent = d.zone || '';
    }

    if (d.inVehicle) {
        setSpeed(d.speed || 0);
        $('gear').textContent = (d.speed || 0) < 1 && d.gear !== 'R' ? 'N' : d.gear;
        $('rpm').style.width = `${d.engineOn === false ? 0 : d.rpm}%`;
        $('fuel').style.width = `${d.fuel}%`;
        $('fuel-text').textContent = d.fuel;
        document.querySelector('.fuel').classList.toggle('low', d.fuel <= 15);
        const belt = $('belt');
        belt.classList.toggle('none', !d.hasBelt);
        belt.classList.toggle('on', !!d.seatbelt);
    }
}

window.addEventListener('message', (e) => {
    const msg = e.data;
    if (!msg || !msg.action) return;
    if (msg.action === 'config') {
        cfg = { ...cfg, ...msg.data, show: { ...cfg.show, ...(msg.data.show || {}) } };
        $('unit').textContent = cfg.unit === 'mph' ? 'MPH' : 'KM/H';
    } else if (msg.action === 'update') {
        update(msg.data);
    }
});

buildStats();
buildCompass();

// ---------- Tarayicida acilirsa demo modu ----------
if (typeof GetParentResourceName !== 'function') {
    document.body.style.background = 'linear-gradient(160deg,#3b4a5a,#1d2731 60%,#2c2a24)';
    let t = 0;
    setInterval(() => {
        t += 0.05;
        const speed = Math.round(60 + Math.sin(t) * 55);
        update({
            visible: true,
            inVehicle: true,
            health: 82,
            armor: 45,
            hunger: 64,
            thirst: 18,
            stress: 30,
            underwater: false,
            oxygen: 100,
            voice: 66,
            talking: Math.sin(t * 3) > 0.4,
            heading: Math.round(((t * 20) % 360 + 360) % 360),
            street: 'Vinewood Blvd / Alta St',
            zone: 'Downtown Vinewood',
            speed,
            rpm: Math.round(35 + Math.abs(Math.sin(t * 2)) * 60),
            gear: String(Math.min(5, Math.max(1, Math.ceil(speed / 25)))),
            fuel: 72,
            seatbelt: Math.sin(t / 2) > 0,
            hasBelt: true,
            engineOn: true,
        });
    }, 150);
}
