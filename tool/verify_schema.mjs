import { readFile } from 'node:fs/promises';
import Ajv2020 from 'ajv/dist/2020.js';
import addFormats from 'ajv-formats';

const revision = '780bb6f0803d90a237d47e9bf733d3389680968f';
const base = `https://raw.githubusercontent.com/a2ui-project/a2ui/${revision}/`;
const paths = [
  'specification/v1_0/json/agent_to_renderer.json',
  'specification/v1_0/json/common_types.json',
  'catalogs/basic/v1/catalog.json',
];
const [messages, commonTypes, catalog] = await Promise.all(paths.map(async path => {
  const response = await fetch(base + path, { signal: AbortSignal.timeout(15000) });
  if (!response.ok) throw new Error(`Schema download failed (${response.status}): ${path}`);
  return response.json();
}));

const ajv = new Ajv2020({ strict: false });
addFormats(ajv);
ajv.addSchema(commonTypes);
ajv.addSchema(catalog);
ajv.addSchema(catalog, new URL('catalog.json', messages.$id).href);
ajv.addSchema(commonTypes, new URL('common_types.json', catalog.$id).href);
const validate = ajv.compile(messages);

const { valid, invalid } = JSON.parse(await readFile(process.argv[2], 'utf8'));
for (const message of valid) {
  if (!validate(message)) throw new Error(ajv.errorsText(validate.errors));
}
for (const message of invalid) {
  if (validate(message)) throw new Error('An invalid message passed validation.');
}
console.log(`A2UI v1.0: ${valid.length} valid messages accepted, ${invalid.length} invalid message rejected.`);
