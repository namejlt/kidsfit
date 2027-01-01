#!/usr/bin/env node
// Offline static self-check for the KidsFit OpenHarmony project.
// This is NOT a compiler. It checks file structure, JSON/JSON5-as-JSON,
// resource references, imports/exports, basic ArkTS constraints and assets.

import fs from 'node:fs';
import { createHash } from 'node:crypto';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const errors = [];
const warnings = [];
const passes = [];

const pass = (message) => passes.push(message);
const fail = (message) => errors.push(message);
const warn = (message) => warnings.push(message);
const rel = (name) => path.relative(ROOT, name).replaceAll(path.sep, '/');
const abs = (relativePath) => path.join(ROOT, relativePath);
const exists = (relativePath) => fs.existsSync(abs(relativePath));
const read = (relativePath) => fs.readFileSync(abs(relativePath), 'utf8').replace(/^\uFEFF/, '');
const hashOf = (filePath) => createHash('sha256').update(fs.readFileSync(filePath)).digest('hex');

function walk(directory, extension) {
  const found = [];
  if (!fs.existsSync(directory)) {
    return found;
  }
  for (const entry of fs.readdirSync(directory, { withFileTypes: true })) {
    const full = path.join(directory, entry.name);
    if (entry.isDirectory()) {
      if (['node_modules', 'oh_modules', 'build', '.hvigor'].includes(entry.name)) {
        continue;
      }
      found.push(...walk(full, extension));
    } else if (entry.name.endsWith(extension)) {
      found.push(full);
    }
  }
  return found;
}

function lineOf(text, index) {
  return text.slice(0, index).split('\n').length;
}

// Removes comments and string contents while keeping line breaks and positions.
function blankOutNonCode(text) {
  const result = text.split('');
  let state = 'code';
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    const next = text[i + 1];
    if (state === 'code') {
      if (ch === '/' && next === '/') {
        result[i] = ' ';
        result[i + 1] = ' ';
        i++;
        state = 'line-comment';
      } else if (ch === '/' && next === '*') {
        result[i] = ' ';
        result[i + 1] = ' ';
        i++;
        state = 'block-comment';
      } else if (ch === "'" || ch === '"' || ch === '`') {
        result[i] = ' ';
        state = ch;
      }
    } else if (state === 'line-comment') {
      if (ch === '\n') {
        state = 'code';
      } else {
        result[i] = ' ';
      }
    } else if (state === 'block-comment') {
      if (ch === '*' && next === '/') {
        result[i] = ' ';
        result[i + 1] = ' ';
        i++;
        state = 'code';
      } else if (ch !== '\n') {
        result[i] = ' ';
      }
    } else {
      if (ch === '\\') {
        result[i] = ' ';
        if (i + 1 < text.length && text[i + 1] !== '\n') {
          result[i + 1] = ' ';
          i++;
        }
      } else if (ch === state) {
        result[i] = ' ';
        state = 'code';
      } else if (ch !== '\n') {
        result[i] = ' ';
      }
    }
  }
  return result.join('');
}

const requiredFiles = [
  'AppScope/app.json5',
  'AppScope/resources/base/element/string.json',
  'AppScope/resources/base/media/app_icon.png',
  'build-profile.json5',
  'hvigorfile.ts',
  'oh-package.json5',
  'hvigor/hvigor-config.json5',
  'entry/build-profile.json5',
  'entry/hvigorfile.ts',
  'entry/oh-package.json5',
  'entry/obfuscation-rules.txt',
  'entry/src/main/module.json5',
  'entry/src/main/ets/entryability/EntryAbility.ets',
  'entry/src/main/ets/pages/Index.ets',
  'entry/src/main/ets/pages/ActivityDetail.ets',
  'entry/src/main/ets/pages/Training.ets',
  'entry/src/main/ets/pages/Settings.ets',
  'entry/src/main/ets/components/ActivityBadge.ets',
  'entry/src/main/ets/components/CollapsibleHeader.ets',
  'entry/src/main/ets/components/HomeView.ets',
  'entry/src/main/ets/components/LibraryView.ets',
  'entry/src/main/ets/components/MoodSheet.ets',
  'entry/src/main/ets/components/PlanCard.ets',
  'entry/src/main/ets/components/ResumeCard.ets',
  'entry/src/main/ets/model/Models.ets',
  'entry/src/main/ets/common/Theme.ets',
  'entry/src/main/ets/common/DateUtils.ets',
  'entry/src/main/ets/service/KidsFitStore.ets',
  'entry/src/main/ets/service/Planner.ets',
  'entry/src/main/ets/service/SoundService.ets',
  'entry/src/main/resources/base/element/string.json',
  'entry/src/main/resources/base/element/color.json',
  'entry/src/main/resources/base/profile/main_pages.json',
  'entry/src/main/resources/base/media/icon.png',
  'entry/src/main/resources/base/media/startIcon.png',
  'entry/src/main/resources/rawfile/activities.json',
  'entry/src/main/resources/rawfile/kidsfit_start.wav',
  'entry/src/main/resources/rawfile/kidsfit_step.wav',
  'entry/src/main/resources/rawfile/kidsfit_finish.wav',
  'entry/src/main/resources/rawfile/kidsfit_stop.wav',
  'README.md',
  'tools/generate_icons.ps1',
  'tools/static-check.mjs'
];

const missingFiles = requiredFiles.filter((name) => !exists(name));
if (missingFiles.length > 0) {
  fail(`缺失必需文件: ${missingFiles.join(', ')}`);
} else {
  pass(`工程结构: ${requiredFiles.length} 个必需文件齐全`);
}

// ---------------------------------------------------------------------------
// JSON / JSON5
// ---------------------------------------------------------------------------
const jsonFiles = [
  ...walk(abs('AppScope'), '.json'),
  ...walk(abs('entry/src/main/resources'), '.json'),
  ...walk(abs('.'), '.json5')
];
const parsedJson = new Map();
for (const file of jsonFiles) {
  const name = rel(file);
  if (name.startsWith('tools/') || name.includes('node_modules')) {
    continue;
  }
  try {
    parsedJson.set(name, JSON.parse(fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, '')));
  } catch (error) {
    fail(`JSON/JSON5 解析失败 ${name}: ${error.message}`);
  }
}
pass(`JSON/JSON5-as-JSON: 解析 ${parsedJson.size} 个文件（配置文件均为严格 JSON 子集）`);

const appConfig = parsedJson.get('AppScope/app.json5');
if (appConfig && appConfig.app) {
  const app = appConfig.app;
  if (typeof app.bundleName !== 'string' || !/^[a-z][a-z0-9]*(\.[a-z][a-z0-9]*)+$/.test(app.bundleName)) {
    fail('AppScope/app.json5: bundleName 不符合反向域名格式');
  } else {
    pass(`AppScope/app.json5: bundleName=${app.bundleName}, versionName=${app.versionName}`);
  }
  if (!Number.isInteger(app.versionCode) || app.versionCode <= 0) {
    fail('AppScope/app.json5: versionCode 必须是正整数');
  }
  if (app.icon !== '$media:app_icon' || app.label !== '$string:app_name') {
    fail('AppScope/app.json5: icon/label 应引用 $media:app_icon / $string:app_name');
  }
} else {
  fail('AppScope/app.json5: 缺少 app 对象');
}

const moduleConfig = parsedJson.get('entry/src/main/module.json5');
let abilities = [];
if (moduleConfig && moduleConfig.module) {
  const mod = moduleConfig.module;
  abilities = Array.isArray(mod.abilities) ? mod.abilities : [];
  if (mod.name !== 'entry' || mod.type !== 'entry' || mod.mainElement !== 'EntryAbility') {
    fail('module.json5: name/type/mainElement 不符合 entry 模块约定');
  } else {
    pass(`module.json5: ${mod.name}/${mod.type}/${mod.mainElement}, pages=${mod.pages}`);
  }
  if (!Array.isArray(mod.deviceTypes) || !mod.deviceTypes.includes('default')) {
    fail('module.json5: deviceTypes 应包含 default（OpenHarmony 默认设备类型）');
  }
  if (mod.requestPermissions !== undefined) {
    fail('module.json5: 隐私边界要求零权限，不应出现 requestPermissions');
  } else {
    pass('module.json5: 未声明 requestPermissions（无网络/存储/传感器权限）');
  }
  if (!Array.isArray(mod.extensionAbilities) || mod.extensionAbilities.length === 0) {
    pass('module.json5: 未声明 extensionAbilities（不需要后台服务）');
  }
} else {
  fail('module.json5: 缺少 module 对象');
}

for (const ability of abilities) {
  if (typeof ability.srcEntry !== 'string' || !ability.srcEntry.startsWith('./ets/')) {
    fail(`module.json5: ability ${ability.name} 的 srcEntry 无效`);
    continue;
  }
  const target = `entry/src/main/${ability.srcEntry.slice(2)}`;
  if (!exists(target)) {
    fail(`module.json5: srcEntry 指向不存在的文件 ${target}`);
  } else if (!read(target).includes(`class ${ability.name}`)) {
    fail(`module.json5: ${target} 中缺少 class ${ability.name}`);
  }
}

const packageRoot = parsedJson.get('oh-package.json5');
const packageEntry = parsedJson.get('entry/oh-package.json5');
if (packageRoot) {
  if (packageRoot.dependencies && Object.keys(packageRoot.dependencies).length > 0) {
    warn('根 oh-package.json5 声明了运行时依赖，请确认它们离线可得');
  } else {
    pass('oh-package.json5: 无第三方运行时依赖');
  }
}
if (packageEntry && packageEntry.name !== 'entry') {
  fail('entry/oh-package.json5: name 应为 entry');
}
const buildProfile = parsedJson.get('build-profile.json5');
if (buildProfile && buildProfile.app && Array.isArray(buildProfile.app.products)) {
  const product = buildProfile.app.products[0];
  if (!product || typeof product.compileSdkVersion !== 'number' || typeof product.compatibleSdkVersion !== 'number') {
    fail('build-profile.json5: OpenHarmony 模式需要数字 compileSdkVersion 与 compatibleSdkVersion');
  } else if (product.compileSdkVersion !== 12 || product.compatibleSdkVersion !== 12) {
    fail(`build-profile.json5: SDK 不是 API 12: compile=${product.compileSdkVersion}, compatible=${product.compatibleSdkVersion}`);
  } else if (product.runtimeOS !== 'OpenHarmony') {
    fail(`build-profile.json5: runtimeOS 应为 OpenHarmony，实际为 ${product.runtimeOS}`);
  } else {
    pass(`build-profile.json5: compileSdkVersion=${product.compileSdkVersion}, compatibleSdkVersion=${product.compatibleSdkVersion}, runtimeOS=${product.runtimeOS}`);
  }
} else {
  fail('build-profile.json5: 缺少 app.products');
}

// ---------------------------------------------------------------------------
// main_pages and entry pages
// ---------------------------------------------------------------------------
const mainPages = parsedJson.get('entry/src/main/resources/base/profile/main_pages.json');
if (mainPages && Array.isArray(mainPages.src)) {
  for (const page of mainPages.src) {
    const pageFile = `entry/src/main/ets/${page}.ets`;
    if (!exists(pageFile)) {
      fail(`main_pages.json: 页面不存在 ${page}`);
      continue;
    }
    const code = read(pageFile);
    if (!/@Entry\s+@Component|@Component\s+@Entry/.test(code)) {
      fail(`main_pages.json: ${page} 缺少 @Entry/@Component 装饰器`);
    }
  }
  for (const pageFile of walk(abs('entry/src/main/ets/pages'), '.ets')) {
    const pageName = rel(pageFile).replace('entry/src/main/ets/', '').replace(/\.ets$/, '');
    if (!mainPages.src.includes(pageName)) {
      fail(`main_pages.json: 漏列页面 ${pageName}`);
    }
  }
  pass(`main_pages.json: ${mainPages.src.join(', ')} 均存在且带 @Entry`);
} else {
  fail('main_pages.json: 缺少 src 数组');
}

// ---------------------------------------------------------------------------
// Resource references
// ---------------------------------------------------------------------------
function readElementNames(relativePath) {
  const parsed = parsedJson.get(relativePath);
  if (!parsed) {
    return [];
  }
  const result = [];
  for (const kind of ['string', 'color', 'float', 'boolean', 'integer']) {
    if (Array.isArray(parsed[kind])) {
      for (const item of parsed[kind]) {
        if (item && typeof item.name === 'string') {
          result.push(`${kind}:${item.name}`);
        }
      }
    }
  }
  return result;
}

function mediaNames(prefix) {
  return fs.readdirSync(abs(prefix)).filter((name) => /\.(png|jpg|jpeg|svg|webp)$/i.test(name))
    .map((name) => name.replace(/\.[^.]+$/, ''));
}

const scopes = {
  AppScope: {
    resources: new Set([
      ...readElementNames('AppScope/resources/base/element/string.json'),
      ...mediaNames('AppScope/resources/base/media').map((name) => `media:${name}`)
    ])
  },
  entry: {
    resources: new Set([
      ...readElementNames('entry/src/main/resources/base/element/string.json'),
      ...readElementNames('entry/src/main/resources/base/element/color.json'),
      ...mediaNames('entry/src/main/resources/base/media').map((name) => `media:${name}`),
      ...fs.readdirSync(abs('entry/src/main/resources/base/profile'))
        .filter((name) => name.endsWith('.json'))
        .map((name) => `profile:${name.replace(/\.json$/, '')}`)
    ])
  }
};

let resourceRefCount = 0;
function checkDollarRefs(text, scopeName, fileName) {
  const scope = scopes[scopeName];
  for (const match of text.matchAll(/\$(string|media|color|profile|float|boolean|integer):([A-Za-z0-9_]+)/g)) {
    resourceRefCount++;
    const key = `${match[1]}:${match[2]}`;
    if (!scope.resources.has(key)) {
      fail(`${fileName}: 资源引用 $${key} 未在 ${scopeName}/resources 中定义`);
    }
  }
  for (const match of text.matchAll(/\$r\(\s*['"]app\.(string|media|color|profile|float|boolean|integer)\.([A-Za-z0-9_]+)['"]\s*\)/g)) {
    resourceRefCount++;
    const key = `${match[1]}:${match[2]}`;
    if (!scope.resources.has(key)) {
      fail(`${fileName}: 资源引用 app.${key} 未在 entry/resources 中定义`);
    }
  }
}

for (const file of walk(abs('AppScope'), '.json5')) {
  checkDollarRefs(fs.readFileSync(file, 'utf8'), 'AppScope', rel(file));
}
for (const file of [
  ...walk(abs('entry/src/main/ets'), '.ets').map((f) => rel(f)),
  'entry/src/main/module.json5',
  'entry/src/main/resources/base/element/string.json',
  'entry/src/main/resources/base/element/color.json',
  'entry/src/main/resources/base/profile/main_pages.json'
]) {
  if (exists(file)) {
    checkDollarRefs(read(file), 'entry', file);
  }
}
pass(`资源引用: 检查 ${resourceRefCount} 处 $string/$media/$color/$profile/$r 引用`);

// ---------------------------------------------------------------------------
// Imports / exports and basic ArkTS checks
// ---------------------------------------------------------------------------
const etsFiles = walk(abs('entry'), '.ets');
const allEts = new Map();
for (const file of etsFiles) {
  allEts.set(rel(file), fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, ''));
}

const allowedKits = new Set([
  '@kit.AbilityKit',
  '@kit.ArkData',
  '@kit.ArkTS',
  '@kit.ArkUI',
  '@kit.BasicServicesKit',
  '@kit.MediaKit'
]);

function exportNames(text) {
  const names = new Set();
  for (const match of text.matchAll(/^\s*export\s+(?:default\s+)?(?:abstract\s+)?(?:async\s+)?(?:class|struct|interface|function|const|let|var|enum|type)\s+([A-Za-z_$][\w$]*)/gm)) {
    names.add(match[1]);
  }
  return names;
}

for (const file of etsFiles) {
  const name = rel(file);
  const original = fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, '');
  const code = blankOutNonCode(original);
  // Delimiter balance (strings/comments blanked, positions preserved).
  const stack = [];
  let delimiterProblem = '';
  for (let i = 0; i < code.length; i++) {
    const ch = code[i];
    if (ch === '(' || ch === '[' || ch === '{') {
      stack.push({ ch, i });
    } else if (ch === ')' || ch === ']' || ch === '}') {
      const expected = ch === ')' ? '(' : ch === ']' ? '[' : '{';
      const last = stack.pop();
      if (!last || last.ch !== expected) {
        delimiterProblem = `第 ${lineOf(code, i)} 行多出或不匹配 '${ch}'`;
        break;
      }
    }
  }
  if (!delimiterProblem && stack.length > 0) {
    delimiterProblem = `第 ${lineOf(code, stack[stack.length - 1].i)} 行的 '${stack[stack.length - 1].ch}' 未闭合`;
  }
  if (delimiterProblem) {
    fail(`${name}: 括号不平衡: ${delimiterProblem}`);
  }

  for (const match of code.matchAll(/\b(any|unknown|never)\b/g)) {
    // `never` is not a forbidden ArkTS type in the same way, but flag it for review.
    fail(`${name}:${lineOf(code, match.index)}: 使用了 ArkTS 严格模式不建议的类型 '${match[1]}'`);
  }
  for (const match of code.matchAll(/:\s*object\b|\bas\s+object\b/g)) {
    fail(`${name}:${lineOf(code, match.index)}: 使用了 ArkTS 限制的 object 类型`);
  }
  for (const match of code.matchAll(/(?:^|\n)\s*(?:\.\.\.|,\s*\.\.\.)(?=\w)/g)) {
    warn(`${name}:${lineOf(code, match.index)}: 可能的对象展开语法，建议复核 ArkTS 限制`);
  }
  for (const match of code.matchAll(/@Builder\s+\w+\s*\(([^)]*)\)/g)) {
    if (match[1].includes('=>')) {
      fail(`${name}:${lineOf(code, match.index)}: @Builder 参数中不应使用方法/回调类型; 请改用 this 状态`);
    }
  }
  if (original.includes('@Component') && !original.includes('build(')) {
    fail(`${name}: 有 @Component 但缺少 build()`);
  }
  if (original.includes('@Entry') && !/@Entry\s+@Component|@Component\s+@Entry/.test(original)) {
    fail(`${name}: @Entry 应与 @Component 成对使用`);
  }
  if (original.includes('@Entry') && !/struct\s+\w+\s*\{/.test(original)) {
    fail(`${name}: @Entry 页面应由 struct 定义`);
  }

  const withoutImports = original.replace(/import[\s\S]*?from\s*['"][^'"]+['"];?/g, '');
  for (const match of original.matchAll(/import\s*\{([\s\S]*?)\}\s*from\s*['"]([^'"]+)['"];?/g)) {
    const specifier = match[2];
    const names = match[1].split(',').map((item) => item.trim().split(/\s+as\s+/)[0]).filter(Boolean);
    if (specifier.startsWith('.')) {
      const targetBase = path.resolve(path.dirname(file), specifier);
      const target = targetBase + '.ets';
      if (!fs.existsSync(target)) {
        fail(`${name}: 相对导入不存在 ${specifier}`);
        continue;
      }
      const targetName = rel(target);
      const targetExports = exportNames(allEts.get(targetName) ?? fs.readFileSync(target, 'utf8'));
      for (const imported of names) {
        if (!targetExports.has(imported)) {
          fail(`${name}: 从 ${specifier} 导入了未导出的符号 '${imported}'`);
        }
        if (!new RegExp(`\\b${imported.replace(/[$]/g, '\\$&')}\\b`).test(withoutImports)) {
          warn(`${name}: 导入了但似乎未使用 '${imported}'（来自 ${specifier}）`);
        }
      }
    } else if (specifier.startsWith('@kit.')) {
      if (!allowedKits.has(specifier)) {
        warn(`${name}: 未对照 SDK 声明的 Kit 导入 '${specifier}'，请复核 API 12 是否可用`);
      }
      for (const imported of names) {
        if (!new RegExp(`\\b${imported.replace(/[$]/g, '\\$&')}\\b`).test(withoutImports)) {
          warn(`${name}: 导入了但似乎未使用 '${imported}'（来自 ${specifier}）`);
        }
      }
    } else {
      warn(`${name}: 无法本地验证的模块导入 '${specifier}'`);
    }
  }
  for (const match of code.matchAll(/await\s+router\.back\(\)/g)) {
    warn(`${name}:${lineOf(code, match.index)}: router.back() 返回 void，通常不需要 await`);
  }
  for (const match of code.matchAll(/\b(fetch\s*\(|XMLHttpRequest|WebSocket|axios|http\.createHttp|@kit\.NetworkKit|@ohos\.net|@kit\.RemoteCommunicationKit)/g)) {
    fail(`${name}:${lineOf(code, match.index)}: 发现可能联网的 API '${match[1]}'，与离线隐私承诺冲突`);
  }
  for (const match of code.matchAll(/\b(console\.(log|info|debug|warn|error)|hilog\.\w+)\s*\(/g)) {
    warn(`${name}:${lineOf(code, match.index)}: 使用日志 API，确认不输出儿童个人信息`);
  }
}

if (allEts.size > 0) {
  pass(`ArkTS 源码: ${allEts.size} 个 .ets 文件，括号/字符串/注释扫描完成`);
}

// ---------------------------------------------------------------------------
// Assets: PNG signatures/dimensions, WAV header, catalog content
// ---------------------------------------------------------------------------
function pngInfo(relativePath) {
  const buffer = fs.readFileSync(abs(relativePath));
  const signature = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  if (buffer.length < 24 || !buffer.subarray(0, 8).equals(signature) || buffer.subarray(12, 16).toString('ascii') !== 'IHDR') {
    return null;
  }
  return { width: buffer.readUInt32BE(16), height: buffer.readUInt32BE(20), bytes: buffer.length };
}

for (const png of [
  'AppScope/resources/base/media/app_icon.png',
  'entry/src/main/resources/base/media/icon.png',
  'entry/src/main/resources/base/media/startIcon.png'
]) {
  if (!exists(png)) {
    continue;
  }
  const info = pngInfo(png);
  if (!info) {
    fail(`PNG 无效: ${png}`);
  } else if (info.width < 192 || info.height < 192) {
    warn(`图标尺寸偏小: ${png} = ${info.width}x${info.height}`);
  } else {
    pass(`PNG: ${path.basename(png)} ${info.width}x${info.height}, ${info.bytes} bytes`);
  }
}

function wavInfo(relativePath) {
  const buffer = fs.readFileSync(abs(relativePath));
  if (buffer.length < 44 || buffer.subarray(0, 4).toString('ascii') !== 'RIFF' ||
    buffer.subarray(8, 12).toString('ascii') !== 'WAVE') {
    return null;
  }
  let offset = 12;
  let fmt = null;
  let dataBytes = 0;
  while (offset + 8 <= buffer.length) {
    const id = buffer.subarray(offset, offset + 4).toString('ascii');
    const size = buffer.readUInt32LE(offset + 4);
    if (id === 'fmt ') {
      fmt = {
        format: buffer.readUInt16LE(offset + 8),
        channels: buffer.readUInt16LE(offset + 10),
        sampleRate: buffer.readUInt32LE(offset + 12),
        bits: buffer.readUInt16LE(offset + 22)
      };
    } else if (id === 'data') {
      dataBytes = Math.min(size, buffer.length - offset - 8);
    }
    offset += 8 + size + (size % 2);
  }
  if (!fmt) {
    return null;
  }
  const bytesPerSecond = fmt.sampleRate * fmt.channels * (fmt.bits / 8);
  return { ...fmt, bytes: buffer.length, dataBytes, seconds: dataBytes / bytesPerSecond };
}

const cueFiles = ['kidsfit_start.wav', 'kidsfit_step.wav', 'kidsfit_finish.wav', 'kidsfit_stop.wav'];
for (const cueFile of cueFiles) {
  const cuePath = `entry/src/main/resources/rawfile/${cueFile}`;
  const wav = wavInfo(cuePath);
  if (!wav) {
    fail(`${cueFile}: 不是可解析的 RIFF/WAVE 文件`);
  } else if (wav.format !== 1 || wav.bits !== 16 || wav.channels !== 1 || wav.sampleRate !== 44100) {
    fail(`${cueFile}: 预期 PCM/16-bit/mono/44100 Hz，实际 format=${wav.format}, bits=${wav.bits}, channels=${wav.channels}, sampleRate=${wav.sampleRate}`);
  } else if (wav.seconds <= 0 || wav.seconds > 2) {
    fail(`${cueFile}: 时长 ${wav.seconds.toFixed(2)}s 不在 0–2s 的短音范围`);
  } else {
    pass(`WAV: ${cueFile}, PCM mono ${wav.sampleRate} Hz ${wav.bits}-bit, ${wav.seconds.toFixed(2)}s, ${wav.bytes} bytes, sha256 ${hashOf(abs(cuePath)).slice(0, 12)}…`);
  }
}

const flutterAudioSource = path.resolve(ROOT, '../kidsfit_app/android/app/src/main/res/raw');
if (fs.existsSync(flutterAudioSource)) {
  const mismatchedCues = [];
  for (const cueFile of cueFiles) {
    const sourceFile = path.join(flutterAudioSource, cueFile);
    const localFile = abs(`entry/src/main/resources/rawfile/${cueFile}`);
    if (!fs.existsSync(sourceFile)) {
      mismatchedCues.push(`${cueFile}（Flutter 源文件缺失）`);
    } else if (hashOf(sourceFile) !== hashOf(localFile)) {
      mismatchedCues.push(cueFile);
    }
  }
  if (mismatchedCues.length > 0) {
    fail(`音频与 Flutter res/raw 不一致: ${mismatchedCues.join(', ')}`);
  } else {
    pass('音频同步: 4 个 WAV 与 Flutter res/raw 逐文件 SHA-256 相同');
  }
}

const catalog = parsedJson.get('entry/src/main/resources/rawfile/activities.json');
if (!catalog || !Array.isArray(catalog.activities)) {
  fail('activities.json: 缺少 activities 数组');
} else {
  const activities = catalog.activities;
  const ids = new Set();
  const bands = new Map();
  const domains = ['移动', '稳定', '操控'];
  const categoryLabels = new Map([
    ['balance', '平衡与稳定'],
    ['locomotion', '移动与协调'],
    ['manipulation', '操控与手眼'],
    ['rhythm', '节奏与律动'],
    ['reaction', '反应与变向'],
    ['strength', '力量与耐力'],
    ['mobility', '柔韧与放松'],
    ['together', '亲子合作']
  ]);
  const seenCategories = new Set();
  const problems = [];
  const requiredStringFields = [
    'id', 'title', 'ageBand', 'icon', 'howToPlay', 'lowerStep', 'progressStep',
    'safety', 'stopConditions', 'evidenceLabel', 'designLabel', 'evidenceBoundary', 'reviewNote',
    'categoryId', 'categoryLabel'
  ];
  if (catalog.schemaVersion !== 1) {
    problems.push(`schemaVersion 预期 1，实际 ${catalog.schemaVersion}`);
  }
  if (catalog.reviewStatus !== 'owner_approved') {
    problems.push(`reviewStatus 预期 owner_approved，实际 ${catalog.reviewStatus}`);
  }
  if (typeof catalog.note !== 'string' || !catalog.note.includes('不能替代') || !catalog.note.includes('不代表')) {
    problems.push('内容 note 缺少“不能替代医疗评估或治疗 / 不代表单项疗效验证”的证据边界措辞');
  }
  for (const activity of activities) {
    if (ids.has(activity.id)) {
      problems.push(`重复活动 id: ${activity.id}`);
    }
    ids.add(activity.id);
    bands.set(activity.ageBand, (bands.get(activity.ageBand) ?? 0) + 1);
    if (activity.status !== 'owner_approved') {
      problems.push(`${activity.id}: status 预期 owner_approved，实际 ${activity.status}`);
    }
    for (const field of requiredStringFields) {
      if (typeof activity[field] !== 'string' || activity[field].length === 0) {
        problems.push(`${activity.id}: 字段 ${field} 为空或不是字符串`);
      }
    }
    for (const listField of ['steps', 'fmsTags', 'equipment', 'sourceRefs', 'secondaryCoordination']) {
      if (!Array.isArray(activity[listField]) || typeof activity[listField].some === 'undefined') {
        problems.push(`${activity.id}: 字段 ${listField} 不是数组`);
      }
    }
    if (!Array.isArray(activity.steps) || activity.steps.length === 0) {
      problems.push(`${activity.id}: steps 为空`);
    }
    if (!Array.isArray(activity.fmsTags) || !domains.includes(activity.fmsTags[0])) {
      problems.push(`${activity.id}: fmsTags[0] 不是 ${domains.join('/')}`);
    }
    if (!categoryLabels.has(activity.categoryId)) {
      problems.push(`${activity.id}: 未知 categoryId ${activity.categoryId}`);
    } else {
      seenCategories.add(activity.categoryId);
      if (activity.categoryLabel !== categoryLabels.get(activity.categoryId)) {
        problems.push(`${activity.id}: categoryLabel 与 ${activity.categoryId} 的标准名称不一致`);
      }
    }
    if (typeof activity.canSolo !== 'boolean' || typeof activity.canWithFamily !== 'boolean' ||
      (activity.canSolo === false && activity.canWithFamily === false)) {
      problems.push(`${activity.id}: canSolo/canWithFamily 组合无效`);
    }
    if (!Number.isFinite(activity.estimatedMinutes) || activity.estimatedMinutes <= 0) {
      problems.push(`${activity.id}: estimatedMinutes 无效`);
    }
  }
  for (const band of ['3-5', '6-8', '9-12']) {
    if ((bands.get(band) ?? 0) !== 18) {
      problems.push(`年龄段 ${band} 应有 18 个活动，实际 ${bands.get(band) ?? 0}`);
    }
  }
  if (seenCategories.size !== categoryLabels.size) {
    const missingCategories = [...categoryLabels.keys()].filter((category) => !seenCategories.has(category));
    problems.push(`内容分类应覆盖 ${categoryLabels.size} 类，实际 ${seenCategories.size} 类；缺少 ${missingCategories.join(', ')}`);
  }

  const badgeCode = exists('entry/src/main/ets/components/ActivityBadge.ets') ?
    read('entry/src/main/ets/components/ActivityBadge.ets') : '';
  const mappedIcons = new Set([...badgeCode.matchAll(/case\s+'([^']+)'\s*:/g)].map((match) => match[1]));
  for (const activity of activities) {
    if (!mappedIcons.has(activity.icon)) {
      problems.push(`${activity.id}: 图标 ${activity.icon} 未在 ActivityBadge.glyphForIcon 中映射`);
    }
  }
  if (problems.length > 0) {
    for (const problem of problems) {
      fail(`activities.json: ${problem}`);
    }
  } else {
    pass(`内容目录: ${catalog.packVersion}, ${activities.length} 个活动（3–5/6–8/9–12 各 18 个），图标映射与 ${seenCategories.size} 个内容分类齐全`);
    pass(`内容评审状态: reviewStatus=${catalog.reviewStatus}, 每项 status=owner_approved, reviewer=${catalog.reviewer}, reviewDate=${catalog.reviewDate}`);
    pass('内容边界措辞: note 明示“不能替代医疗评估或治疗”与“不代表单项疗效验证”，且所有活动均有 status');
    pass(`内容字段抽检: 每项包含标题、${seenCategories.size} 类中的 categoryId/categoryLabel、步骤、安全提示、停止条件、证据标签、边界、评审说明`);
    const evidenceCounts = new Map();
    for (const activity of activities) {
      const label = typeof activity.evidenceLabel === 'string' ? activity.evidenceLabel.trim() : '';
      if (label.length > 0) {
        evidenceCounts.set(label, (evidenceCounts.get(label) ?? 0) + 1);
      }
    }
    const evidenceSummary = [...evidenceCounts.entries()]
      .sort((left, right) => right[1] - left[1] || left[0].localeCompare(right[0], 'zh-Hans-CN'))
      .map(([label, count]) => `${label}（${count} 项）`)
      .join('、');
    pass(`证据标签分布（按最终内容原样统计）: ${evidenceSummary}`);
  }
  warn('activities.json 的评审状态/适龄与证据边界为从 Flutter 仓库同步的内容；本次未重新做医学或儿童发展学评审');
}

const flutterCatalogSource = path.resolve(ROOT, '../kidsfit_app/assets/content/activities.json');
const localCatalogFile = abs('entry/src/main/resources/rawfile/activities.json');
if (fs.existsSync(flutterCatalogSource)) {
  if (hashOf(flutterCatalogSource) !== hashOf(localCatalogFile)) {
    fail('内容同步漂移: harmony rawfile/activities.json 与当前 Flutter assets/content/activities.json 不一致，请重新同步');
  } else {
    pass(`内容同步: 与 Flutter 源文件 SHA-256 相同（${hashOf(localCatalogFile).slice(0, 12)}…，${fs.statSync(localCatalogFile).size} bytes）`);
  }
}

// ---------------------------------------------------------------------------
// Feature wiring spot checks (text-level only; not ArkTS type checking)
// ---------------------------------------------------------------------------
const libraryCode = exists('entry/src/main/ets/components/LibraryView.ets') ?
  read('entry/src/main/ets/components/LibraryView.ets') : '';
const libraryChecks = [
  ['内容分类独立状态', /@State\s+categoryFilter\s*:\s*string/],
  ['内容分类过滤条件', /activity\.categoryId\s*!==\s*this\.categoryFilter/],
  ['内容分类横向滚动 chips', /\.scrollable\(ScrollDirection\.Horizontal\)/],
  ['内容分类标准标签 helper', /activityCategoryLabel\(filter\)/],
  ['搜索包含分类字段', /activity\.categoryId\s*\+\s*'\s*'\s*\+\s*activity\.categoryLabel/],
  ['保留年龄段筛选', /this\.ageFilterLabel\(filter\)/],
  ['保留运动类别筛选', /this\.domainFilterLabel\(filter\)/]
];
for (const [label, pattern] of libraryChecks) {
  if (pattern.test(libraryCode)) {
    pass(`功能接线: 玩法库${label}`);
  } else {
    fail(`玩法库缺少接线: ${label}`);
  }
}

const soundCode = exists('entry/src/main/ets/service/SoundService.ets') ?
  read('entry/src/main/ets/service/SoundService.ets') : '';
const soundMappingOk = cueFiles.every((cueFile) => soundCode.includes(`'${cueFile}'`)) &&
  soundCode.includes('async playCue(context: common.UIAbilityContext, cue: string): Promise<boolean>');
if (soundMappingOk) {
  pass('功能接线: SoundService 将 start/step/finish/stop 映射到 4 个 rawfile WAV，并通过 AVPlayer 播放');
} else {
  fail('SoundService 缺少 cue 参数或四个 WAV 文件映射');
}

const trainingCode = exists('entry/src/main/ets/pages/Training.ets') ?
  read('entry/src/main/ets/pages/Training.ets') : '';
const resumeBlock = trainingCode.slice(trainingCode.indexOf('private async togglePause'),
  trainingCode.indexOf('private async changeStep'));
const stepBlock = trainingCode.slice(trainingCode.indexOf('private async changeStep'),
  trainingCode.indexOf('private async changeCueMode'));
const moodBlock = trainingCode.slice(trainingCode.indexOf('private async selectMood'),
  trainingCode.indexOf('private async leaveTraining'));
const trainingCueChecks = [
  ['新开始 → start', trainingCode.includes('this.playCueSound(SoundCueIds.START);')],
  ['暂停后继续 → step', resumeBlock.includes('this.playCueSound(SoundCueIds.STEP);')],
  ['切换步骤 → step', stepBlock.includes('this.playCueSound(SoundCueIds.STEP);')],
  ['完成/提前结束 → finish/stop', moodBlock.includes('this.playCueSound(result.record.completed ? SoundCueIds.FINISH : SoundCueIds.STOP);')],
  ['练习时尊重静音开关', trainingCode.includes('store.getSettings().soundEnabled')],
  ['音效可选且不阻塞训练', trainingCode.includes('await soundService.playCue(getContext(this) as common.UIAbilityContext, cue)')]
];
for (const [label, ok] of trainingCueChecks) {
  if (ok) {
    pass(`功能接线: 训练${label}`);
  } else {
    fail(`训练音效接线缺失: ${label}`);
  }
}

const settingsCode = exists('entry/src/main/ets/pages/Settings.ets') ?
  read('entry/src/main/ets/pages/Settings.ets') : '';
const settingsCueChecks = [
  ['四个提示音的试听选项来自 SoundService', settingsCode.includes('soundCueOptions()')],
  ['试听使用选中的 cue', settingsCode.includes('soundService.playCue(getContext(this) as common.UIAbilityContext, cue)')],
  ['静音开关持久化为 soundEnabled', settingsCode.includes('soundEnabled: this.soundEnabled')],
  ['保留静音 Toggle', settingsCode.includes('Toggle({ type: ToggleType.Switch, isOn: this.soundEnabled })')]
];
for (const [label, ok] of settingsCueChecks) {
  if (ok) {
    pass(`功能接线: 设置${label}`);
  } else {
    fail(`设置音效接线缺失: ${label}`);
  }
}

// ---------------------------------------------------------------------------
// Report
// ---------------------------------------------------------------------------
console.log('KidsFit OpenHarmony Static Check');
console.log('Harmony root:', ROOT);
console.log('');
for (const line of passes) {
  console.log('PASS  ' + line);
}
if (warnings.length > 0) {
  console.log('');
  for (const line of warnings) {
    console.log('WARN  ' + line);
  }
}
if (errors.length > 0) {
  console.log('');
  for (const line of errors) {
    console.log('FAIL  ' + line);
  }
}
console.log('');
console.log(`${passes.length} pass, ${warnings.length} warning(s), ${errors.length} error(s)`);
console.log('Reminder: this script does not invoke ArkTS compiler, hvigor, ohpm, ArkUI previewer, emulator or a device.');
process.exit(errors.length > 0 ? 1 : 0);
