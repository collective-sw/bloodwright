// Compares the Playwright API list with what Bloodwright offers and writes
// docs/playwright-coverage.md. Run from the repository root: node tools/coverage/report.mjs
//
// The list is tools/coverage/playwright-api.json. What Bloodwright offers is in the files
// docs/coverage/*.tsv, one line for each Playwright member:
//   Class.member <tab> status <tab> Bloodwright call <tab> note
// Status is one of: done, partial, planned, none (will not be done, with the reason as the note).
// A member with no line counts as planned. A later file overrides an earlier one. The script
// exits with 1 if a line names a member that Playwright does not have.
import fs from 'node:fs';

const api = JSON.parse(fs.readFileSync('tools/coverage/playwright-api.json', 'utf8'));
const known = new Set();
for (const [cls, members] of Object.entries(api.classes)) for (const m of members) known.add(`${cls}.${m}`);

const rows = new Map();
let bad = 0;
for (const file of fs.readdirSync('docs/coverage').filter((f) => f.endsWith('.tsv')).sort()) {
  for (const [n, line] of fs.readFileSync(`docs/coverage/${file}`, 'utf8').split('\n').entries()) {
    if (!line.trim() || line.startsWith('#')) continue;
    const [member, status, call = '', note = ''] = line.split('\t');
    if (!known.has(member) || !['done', 'partial', 'planned', 'none'].includes(status)) {
      console.error(`${file}:${n + 1}: unknown member or status: ${line}`);
      bad += 1;
      continue;
    }
    rows.set(member, { status, call, note });
  }
}

const count = { done: 0, partial: 0, planned: 0, none: 0 };
let text = '# Playwright coverage\n\n' + `Compared with: ${api.source}. Chrome only.\n\n`;
let table = '';
let detail = '';
for (const [cls, members] of Object.entries(api.classes)) {
  const c = { done: 0, partial: 0, planned: 0, none: 0 };
  detail += `\n## ${cls}\n\n| Playwright | Status | Bloodwright | Note |\n|---|---|---|---|\n`;
  for (const m of members) {
    const row = rows.get(`${cls}.${m}`) ?? { status: 'planned', call: '', note: '' };
    c[row.status] += 1;
    count[row.status] += 1;
    detail += `| \`${m}\` | ${row.status} | ${row.call ? '`' + row.call + '`' : ''} | ${row.note} |\n`;
  }
  table += `| ${cls} | ${members.length} | ${c.done} | ${c.partial} | ${c.planned} | ${c.none} |\n`;
}
const total = known.size;
const share = (n) => `${((100 * n) / total).toFixed(0)} percent`;
text += `Of ${total} members: ${count.done} done (${share(count.done)}), ${count.partial} partly done, ${count.planned} planned, ${count.none} will not be done.\n\n`;
text += '| Class | Members | Done | Partly | Planned | Not done |\n|---|---|---|---|---|---|\n' + table + detail;
fs.writeFileSync('docs/playwright-coverage.md', text);
console.log(`${total} members: done ${count.done}, partial ${count.partial}, planned ${count.planned}, none ${count.none}`);
process.exit(bad ? 1 : 0);
