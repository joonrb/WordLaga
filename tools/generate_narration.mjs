import { createHash } from 'node:crypto';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { KokoroTTS, env } from 'kokoro-js';

const [project, model, output, cache] = process.argv.slice(2).map(path => resolve(path));
if (!project || !model || !output || !cache) {
  throw new Error('Usage: node generate_narration.mjs PROJECT MODEL OUTPUT CACHE');
}

const sampleRate = 24000;
const maxPackSize = 160 * sampleRate * 2;
const voice = 'af_heart';
const version = 'Kokoro-82M-v1.0-ONNX-fp32';
const entries = new Map();
for (const filename of ['vocabulary.gd', 'wordnet_vocabulary.gd']) {
  const source = await readFile(join(project, filename), 'utf8');
  for (const [, word, definition] of source.matchAll(/^\s*"([A-Z]{3,8})": ("(?:[^"\\]|\\.)*"),\s*$/gm)) {
    if (!entries.has(word)) entries.set(word, JSON.parse(definition));
  }
}
if (entries.size === 0) throw new Error('No vocabulary found');

await mkdir(output, { recursive: true });
await mkdir(cache, { recursive: true });
env.allowRemoteModels = false;
let tts;

function toPcm(samples) {
  let first = samples.findIndex(value => Math.abs(value) > 0.004);
  let last = samples.findLastIndex(value => Math.abs(value) > 0.004);
  if (first < 0 || last - first < sampleRate * 0.12) throw new Error('Empty or truncated speech');
  first = Math.max(0, first - Math.round(sampleRate * 0.05));
  last = Math.min(samples.length - 1, last + Math.round(sampleRate * 0.09));
  const selected = samples.subarray(first, last + 1);
  let peak = 0;
  let energy = 0;
  for (const sample of selected) {
    peak = Math.max(peak, Math.abs(sample));
    energy += sample * sample;
  }
  const gain = Math.min(0.84 / peak, 0.13 / Math.sqrt(energy / selected.length));
  const pcm = Buffer.alloc(selected.length * 2);
  const fade = Math.round(sampleRate * 0.009);
  for (let index = 0; index < selected.length; index++) {
    const envelope = Math.min(1, index / fade, (selected.length - 1 - index) / fade);
    pcm.writeInt16LE(Math.round(selected[index] * gain * envelope * 32767), index * 2);
  }
  return pcm;
}

async function synthesize(text, speed) {
  const key = createHash('sha256').update(JSON.stringify([version, voice, text, speed])).digest('hex');
  const file = join(cache, key + '.pcm');
  try {
    return await readFile(file);
  } catch (error) {
    if (error.code !== 'ENOENT') throw error;
  }
  tts ??= await KokoroTTS.from_pretrained(model, { dtype: 'fp32', device: 'cpu' });
  const clip = await tts.generate(text, { voice, speed });
  if (clip.sampling_rate !== sampleRate) throw new Error('Unexpected narration sample rate');
  const pcm = toPcm(clip.audio);
  await writeFile(file, pcm);
  return pcm;
}

function wav(data) {
  const header = Buffer.alloc(44);
  header.write('RIFF', 0);
  header.writeUInt32LE(36 + data.length, 4);
  header.write('WAVEfmt ', 8);
  header.writeUInt32LE(16, 16);
  header.writeUInt16LE(1, 20);
  header.writeUInt16LE(1, 22);
  header.writeUInt32LE(sampleRate, 24);
  header.writeUInt32LE(sampleRate * 2, 28);
  header.writeUInt16LE(2, 32);
  header.writeUInt16LE(16, 34);
  header.write('data', 36);
  header.writeUInt32LE(data.length, 40);
  return Buffer.concat([header, data]);
}

const index = [];
let buffers = [];
let packSize = 0;
let pack = 0;
async function flush() {
  const filename = `voices_${pack}.wav`;
  await writeFile(join(output, filename), wav(Buffer.concat(buffers)));
  const source = `res://audio/narration/${filename}`;
  const hash = createHash('md5').update(source).digest('hex');
  const imported = `res://.godot/imported/${filename}-${hash}.sample`;
  // The index uses raw PCM byte offsets, so Godot must not transform the PCM.
  await writeFile(join(output, filename + '.import'), `[remap]

importer="wav"
type="AudioStreamWAV"
path="${imported}"

[deps]

source_file="${source}"
dest_files=["${imported}"]

[params]

force/8_bit=false
force/mono=false
force/max_rate=false
force/max_rate_hz=44100
edit/trim=false
edit/normalize=false
edit/loop_mode=0
edit/loop_begin=0
edit/loop_end=-1
compress/mode=0
`);
  pack++;
  packSize = 0;
  buffers = [];
}

for (const [word, meaning] of [...entries].sort(([a], [b]) => a.localeCompare(b))) {
  const spokenWord = word[0] + word.slice(1).toLowerCase();
  const shortClip = await synthesize(spokenWord + '.', 0.90);
  const meaningClip = await synthesize(spokenWord + '. ' + meaning, 0.96);
  if (packSize + shortClip.length + meaningClip.length > maxPackSize && packSize > 0) await flush();
  index.push(`\t"${word}": [Vector3i(${pack}, ${packSize}, ${shortClip.length}), Vector3i(${pack}, ${packSize + shortClip.length}, ${meaningClip.length})],`);
  buffers.push(shortClip, meaningClip);
  packSize += shortClip.length + meaningClip.length;
  if (word === 'CAT') await writeFile(join(cache, 'cat_sample.wav'), wav(meaningClip));
  if (index.length % 5 === 0) console.log(`Generated ${index.length}/${entries.size} words`);
}
if (packSize > 0) await flush();
await writeFile(join(output, 'narration_index.gd'),
  ['extends RefCounted', '', '# Generated by tools/generate_narration.mjs.',
   '# Each clip records its pack, PCM byte offset, and byte length.',
   'const CLIPS := {', ...index, '}', ''].join('\n'));
console.log(`Built ${entries.size * 2} clips in ${pack} offline audio packs.`);
