const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { test } = require('node:test');

// Execute the actual inline action script, so tests cannot drift from the workflow.
const workflow = fs.readFileSync(path.join(__dirname, '../workflows/update-basyx-images.yml'), 'utf8');
const script = workflow.match(/^          script: \|\n((?:            .*\n|\n)+)/m)?.[1];
assert.ok(script, 'Cannot locate inline updater script');
const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;
const update = new AsyncFunction('github', 'core', 'require', 'fetch', 'process', script.replace(/^ {12}/gm, ''));

const release = (tag, extra = {}) => ({ tag_name: tag, published_at: '2026-12-14T10:00:00Z', ...extra });
const goImage = name => `    repository: eclipsebasyx/${name}-go\n    pullPolicy: IfNotPresent\n    tag: ""\n    digest: ""`;
const fixture = () => ({
  'charts/basyx/values.yaml': [
    'aasEnvironment:\n  image:', goImage('aasenvironment'),
    'submodelRepository:\n  image:', goImage('submodelrepository'),
    'basyxStudio:\n  enabled: false\n  image:',
    '    repository: eclipsebasyx/basyx-studio\n    tag: "0.4.0"\n    pullPolicy: IfNotPresent',
    'datalink:\n  enabled: false\n  image:',
    '    repository: eclipsebasyx/datalink\n    tag: "0.1.0"\n    digest: ""',
    'next:\n  image:\n    tag: "0.1.0"\n',
  ].join('\n'),
  'charts/basyx/Chart.yaml': 'name: basyx\nversion: 3.20.0\nappVersion: "1.1.6"\n',
  'CHANGELOG.md': '# Changelog\n\nIntro.\n\n## 3.20.0 (2026-12-16)\n\nOld note.\n',
});

async function run(target, { releases = [], tags = [], files = fixture(), manifestStatus = () => 200, authStatus = 200, token = 'pull-token' } = {}) {
  const outputs = {};
  const calls = [];
  const github = {
    rest: { repos: { listReleases() {}, listTags() {} } },
    async paginate(method, options) {
      assert.equal(options.owner, 'eclipse-basyx');
      if (method === this.rest.repos.listReleases) return releases;
      assert.equal(method, this.rest.repos.listTags);
      return tags.map(name => ({ name }));
    },
  };
  await update(github, {
    info() {},
    setOutput(key, value) { outputs[key] = value; },
  }, name => {
    assert.equal(name, 'node:fs');
    return {
      readFileSync: name => { assert.ok(Object.hasOwn(files, name)); return files[name]; },
      writeFileSync: (name, text) => { files[name] = text; },
    };
  }, async (url, options) => {
    calls.push({ url, options });
    const status = url.startsWith('https://auth.docker.io/') ? authStatus : manifestStatus(url);
    return { status, ok: status >= 200 && status < 300, json: async () => ({ token }) };
  }, { env: { TARGET: target } });
  return { files, outputs, calls };
}

const today = new Date().toISOString().slice(0, 10);

test('updates the Studio tag to the newest published release, as a patch', async () => {
  const before = fixture();
  const { files, outputs, calls } = await run('basyx-studio', { releases: [
    release('v0.4.1'), release('v0.4.2', { draft: true }), release('v0.4.3', { prerelease: true }),
    release('v0.4.4', { published_at: null }), release('v0.4.0'), release('v0.3.9'), release('SNAPSHOT'),
  ] });
  assert.equal(outputs.version, '0.4.1');
  assert.equal(outputs['chart-version'], '3.20.1');
  assert.equal(outputs.breaking, 'false');
  assert.equal(outputs.url, 'https://github.com/eclipse-basyx/basyx-studio/releases/tag/v0.4.1');
  assert.equal(files['charts/basyx/values.yaml'], before['charts/basyx/values.yaml'].replace('basyx-studio\n    tag: "0.4.0"', 'basyx-studio\n    tag: "0.4.1"'));
  assert.equal(files['charts/basyx/Chart.yaml'], before['charts/basyx/Chart.yaml'].replace('3.20.0', '3.20.1'));
  assert.equal(files['CHANGELOG.md'], before['CHANGELOG.md'].replace(
    '## 3.20.0 (2026-12-16)',
    `## 3.20.1 (${today})\n\nChart 3.20.1 updates BaSyx Studio to \`0.4.1\`.\n\n## 3.20.0 (2026-12-16)`,
  ));
  assert.equal(calls[1].url, 'https://registry-1.docker.io/v2/eclipsebasyx/basyx-studio/manifests/0.4.1');
  assert.equal(calls[1].options.method, 'HEAD');
  const again = await run('basyx-studio', { files, releases: [release('v0.4.1')] });
  assert.deepEqual(again.outputs, { changed: 'false' });
  assert.equal(again.calls.length, 0);
});

test('updates DataLink from its tags and bumps the chart minor version for a minor release', async () => {
  const before = fixture();
  const { files, outputs } = await run('datalink', { tags: ['v0.1.0', 'v0.2.0', 'v0.1.5', 'v0.3.0-rc1', 'latest'] });
  assert.equal(outputs.version, '0.2.0');
  assert.equal(outputs['chart-version'], '3.21.0');
  assert.equal(outputs.breaking, 'true');
  assert.equal(outputs.url, 'https://github.com/eclipse-basyx/basyx-datalink/tree/v0.2.0');
  assert.equal(files['charts/basyx/values.yaml'], before['charts/basyx/values.yaml'].replace('datalink\n    tag: "0.1.0"', 'datalink\n    tag: "0.2.0"'));
  assert.ok(files['charts/basyx/values.yaml'].endsWith('next:\n  image:\n    tag: "0.1.0"\n'));
});

test('updates appVersion once every Go image is published', async () => {
  const before = fixture();
  const { files, outputs, calls } = await run('go-components', { releases: [release('v1.1.7'), release('v1.1.6')] });
  assert.equal(outputs.version, '1.1.7');
  assert.equal(outputs['chart-version'], '3.20.1');
  assert.equal(outputs.images, '`eclipsebasyx/aasenvironment-go:1.1.7`, `eclipsebasyx/submodelrepository-go:1.1.7`');
  assert.deepEqual(calls.filter(call => call.options.method === 'HEAD').map(call => call.url), [
    'https://registry-1.docker.io/v2/eclipsebasyx/aasenvironment-go/manifests/1.1.7',
    'https://registry-1.docker.io/v2/eclipsebasyx/submodelrepository-go/manifests/1.1.7',
  ]);
  assert.equal(files['charts/basyx/Chart.yaml'], 'name: basyx\nversion: 3.20.1\nappVersion: "1.1.7"\n');
  assert.equal(files['charts/basyx/values.yaml'], before['charts/basyx/values.yaml']);
});

test('waits while any image of the release is missing', async () => {
  const { files, outputs } = await run('go-components', {
    releases: [release('v1.1.7')],
    manifestStatus: url => url.includes('submodelrepository') ? 404 : 200,
  });
  assert.deepEqual(files, fixture());
  assert.deepEqual(outputs, { changed: 'false' });
});

test('equal and older releases leave all files unchanged', async () => {
  const { files, outputs, calls } = await run('basyx-studio', { releases: [release('v0.4.0'), release('v0.3.0')] });
  assert.deepEqual(files, fixture());
  assert.deepEqual(outputs, { changed: 'false' });
  assert.equal(calls.length, 0);
});

test('authentication, rate-limit and server errors fail without editing files', async () => {
  for (const status of [401, 403, 429, 500]) {
    for (const options of [{ authStatus: status }, { manifestStatus: () => status }]) {
      const files = fixture();
      await assert.rejects(run('datalink', { files, tags: ['v0.1.1'], ...options }), new RegExp(`HTTP ${status}`));
      assert.deepEqual(files, fixture());
    }
  }
  await assert.rejects(run('datalink', { tags: ['v0.1.1'], token: null }), /no pull token/);
});

test('invalid configuration causes no partial edits', async () => {
  for (const [target, file, from, to] of [
    ['basyx-studio', 'charts/basyx/values.yaml', 'eclipsebasyx/basyx-studio', 'custom/studio'],
    ['basyx-studio', 'charts/basyx/values.yaml', '"0.4.0"', 'SNAPSHOT'],
    ['datalink', 'charts/basyx/values.yaml', '"0.1.0"\n    digest', '"latest"\n    digest'],
    ['go-components', 'charts/basyx/Chart.yaml', '"1.1.6"', '"1.1"'],
    ['go-components', 'charts/basyx/values.yaml', /tag: ""/g, 'tag: "1.1.6"'],
    ['go-components', 'charts/basyx/values.yaml', 'submodelrepository-go\n', 'submodelrepository-go\n\n'],
    ['basyx-studio', 'charts/basyx/Chart.yaml', '3.20.0', '3.20.0-rc1'],
    ['basyx-studio', 'CHANGELOG.md', '## 3.20.0', 'Missing heading 3.20.0'],
  ]) {
    const files = fixture();
    files[file] = files[file].replace(from, to);
    const before = { ...files };
    await assert.rejects(run(target, { files, releases: [release('v9.0.0')], tags: ['v9.0.0'] }));
    assert.deepEqual(files, before);
  }
  await assert.rejects(run('unknown'), /Unknown target/);
});

test('updates the actual chart files without changing unrelated content', async () => {
  const root = path.join(__dirname, '../..');
  const read = () => Object.fromEntries(Object.keys(fixture()).map(name => [name, fs.readFileSync(path.join(root, name), 'utf8')]));
  for (const target of ['basyx-studio', 'datalink', 'go-components']) {
    const files = read();
    const before = { ...files };
    const { outputs } = await run(target, { files, releases: [release('v99.0.0')], tags: ['v99.0.0'] });
    assert.equal(outputs.changed, 'true', target);
    const changed = Object.keys(files).filter(name => files[name] !== before[name]).sort();
    assert.deepEqual(changed, target === 'go-components'
      ? ['CHANGELOG.md', 'charts/basyx/Chart.yaml']
      : ['CHANGELOG.md', 'charts/basyx/Chart.yaml', 'charts/basyx/values.yaml'], target);
    if (target !== 'go-components') {
      const lines = name => files[name].split('\n').filter((line, i) => line !== before[name].split('\n')[i]);
      assert.deepEqual(lines('charts/basyx/values.yaml'), ['    tag: "99.0.0"'], target);
    } else {
      assert.match(outputs.images, /aasenvironment-go:99\.0\.0/);
      const repositories = before['charts/basyx/values.yaml'].match(/^    repository: eclipsebasyx\/[a-z0-9-]+-go$/gm);
      assert.equal(outputs.images.split(', ').length, repositories.length, outputs.images);
    }
  }
});
