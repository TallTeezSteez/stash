// The buttons under the search box, and what a row says about its clip.
//
//   node --test tests/ui/
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { clip, openPopup, tick } from './popup-page.mjs';

const chips = (p) => p.document.getElementById('filters').querySelectorAll('.chip');
const pressed = (p) => chips(p).filter((c) => c.getAttribute('aria-pressed') === 'true').map((c) => c.textContent);
const asked = (p) => p.all('list_clips').map(({ request }) => request.filter);

test('a button shows one kind of clips, and Esc shows all of them again', async () => {
  const p = await openPopup();
  assert.deepEqual(chips(p).map((c) => c.textContent), ['All', 'Text', 'Links', 'Images', 'Files', 'Pinned']);
  assert.deepEqual(pressed(p), ['All']);
  await p.click(chips(p)[2]);
  assert.deepEqual([asked(p), pressed(p)], [['links'], ['Links']]);
  // The one that is pressed already does nothing.
  await p.click(chips(p)[2]);
  assert.equal(asked(p).length, 1);
  await p.press('Escape');
  assert.deepEqual([asked(p), pressed(p)], [['links', undefined], ['All']]);
  assert.ok(!p.names().includes('hide_popup'), 'the window stays');
  await p.press('Escape');
  assert.ok(p.names().includes('hide_popup'));
});

test('a kind there are no clips of says so', async () => {
  const p = await openPopup({ program: { list_clips: ({ request }) => ({ items: request.filter ? [] : [clip(1)], has_more: false, search_error: null }) } });
  await p.click(chips(p)[5]);
  assert.equal(p.document.getElementById('empty').textContent, 'Nothing here yet');
});

test('a row says which program its clip came from, by the name people know', async () => {
  const from = ['chrome.exe', 'WINWORD.EXE', 'msedge.exe', 'EXCEL.EXE', 'Finder', null, 'ApplicationFrameHost.exe'];
  const p = await openPopup({ clips: from.map((source_app, i) => clip(i + 1, { source_app, created_at: Date.now() })) });
  assert.deepEqual(p.rows().map((r) => r.querySelector('.meta').textContent.split(' · ')[0]), ['Chrome', 'Word', 'Edge', 'Excel', 'Finder', 'just now', 'just now']);
});

test('a link is shown without what every link begins with', async () => {
  const texts = ['https://www.example.com/a/', 'http://example.com', 'www.example.com/x', 'see https://example.com', 'https://'];
  const p = await openPopup({ clips: texts.map((description, i) => clip(i + 1, { description })) });
  assert.deepEqual(p.rows().map((r) => r.querySelector('.text').textContent), ['example.com/a', 'example.com', 'www.example.com/x', 'see https://example.com', 'https://']);
});

test('the pin pins a clip and lets go of it, and pastes nothing', async () => {
  const p = await openPopup({ clips: [clip(1, { sticky: true }), clip(2)] });
  for (const row of p.rows()) await p.click(row.querySelector('.pin'));
  await tick();
  assert.deepEqual(p.all('set_sticky').map(({ id, op }) => [id, op]), [[1, 'remove'], [2, 'top']]);
  assert.ok(!p.names().includes('paste_clips'));
});
