// PURPOSE: Prüft die eingefrorenen Fallrekonstruktionen gegen Schema und Quellenregister (grammatik/empirie/schema.md). Kein Modellbezug.
// ARCHITECTURE: tools/tests
// PIPELINE: test (pnpm run test:tools, CI)
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { join } from 'node:path';

const root = join(import.meta.dirname, '..', '..');
const dir = join(root, 'grammatik', 'empirie');
const ARTEN = new Set(['zustand', 'akteur', 'beziehung', 'information', 'ueberzeugung', 'regel', 'ressource', 'option', 'entscheidung', 'folge', 'widerspruch', 'unbekannt', 'ableitung']);
const KLASSEN = new Set(['dokumentiert', 'akteursaussage', 'ableitung', 'widerspruechlich', 'unbekannt']);
const GESPERRT = ['BER', 'Flughafen', 'Atom', 'Fukushima', 'Irak', 'Iraq', 'Chilcot', 'Horizon', 'Fujitsu', 'Flint'];
// Eingefroren vor dem Modellabgleich (Commit 9395a1c).
const FROZEN: Record<string, string> = {
  'faelle/pkw_maut.json': '2bc55beb5e55297ca3f52e3a9c47a6c50805fbca86450c5938bc6b7d3838fea1',
  'faelle/tarp.json': '54296f75a6f607f3f70ae50909b1ebf7b815dbce747b3e3d68a0eb71086a34b6',
  'faelle/wirecard.json': '32446f62d278db6727464737c08120e7b5c5ba41a1a5fd892e88d22af91e21e6',
  'quellenregister.json': 'c7c04480eafedb7131b7e3eb0ebac154142c8c21afa71cd43d94e14e441a104c',
  'tarp_abstimmungen.json': 'f18f37e472f8d4f809e3fa537fc996a3d591ce3e156acf251076e34a02635d82',
};

type Beleg = { quelle: string; stelle: string };
type Aussage = { id: string; art: string; klasse: string; akteur?: string; quellenzeit?: string; belege: Beleg[] };

test('Rekonstruktionen sind seit dem Einfrieren unverändert', () => {
  for (const [f, h] of Object.entries(FROZEN)) {
    assert.equal(createHash('sha256').update(readFileSync(join(dir, f))).digest('hex'), h, f);
  }
});

test('jede Aussage hat Art, Klasse, Quellenzeit und einen Beleg aus dem Register', () => {
  const reg = JSON.parse(readFileSync(join(dir, 'quellenregister.json'), 'utf8'));
  const ok = new Set(reg.quellen.filter((q: { abruf: string }) => q.abruf === 'ok').map((q: { id: string }) => q.id));
  let n = 0;
  for (const f of readdirSync(join(dir, 'faelle'))) {
    const raw = readFileSync(join(dir, 'faelle', f), 'utf8');
    for (const g of GESPERRT) assert.ok(!raw.includes(g), `${f}: gesperrter Prüffall ${g}`);
    const d = JSON.parse(raw);
    const ids = new Set<string>();
    for (const ep of d.episoden) {
      for (const a of ep.aussagen as Aussage[]) {
        n++;
        assert.ok(!ids.has(a.id), `${a.id} doppelt`);
        ids.add(a.id);
        assert.ok(ARTEN.has(a.art), `${a.id}: art`);
        assert.ok(KLASSEN.has(a.klasse), `${a.id}: klasse`);
        if (a.klasse !== 'unbekannt') assert.ok(a.quellenzeit, `${a.id}: quellenzeit`);
        if (a.art === 'ueberzeugung') assert.ok(a.akteur, `${a.id}: akteur`);
        assert.ok(a.belege.length > 0, `${a.id}: Beleg`);
        for (const b of a.belege) {
          assert.ok(ok.has(b.quelle), `${a.id}: Quelle ${b.quelle}`);
          assert.ok(b.stelle, `${a.id}: Stelle`);
        }
      }
    }
  }
  assert.equal(n, 48);
});

test('Auszählung TARP ergibt die amtlichen Summen', () => {
  const v = JSON.parse(readFileSync(join(dir, 'tarp_abstimmungen.json'), 'utf8'));
  const count = (rc: Record<string, { vote: string }>, w: string) => Object.values(rc).filter((x) => x.vote === w).length;
  assert.deepEqual([count(v.rc674, 'ja'), count(v.rc674, 'nein')], [205, 228]);
  assert.deepEqual([count(v.rc681, 'ja'), count(v.rc681, 'nein')], [263, 171]);
  let switched = 0;
  for (const k of Object.keys(v.rc674)) if (v.rc674[k].vote === 'nein' && v.rc681[k]?.vote === 'ja') switched++;
  assert.equal(switched, 58);
});
