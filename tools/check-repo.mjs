// 仓库级基础检查（供 CI 调用）：
// 1. 所有 .json / .json5 可正常解析
// 2. 没有误提交签名证书、构建产物、本地路径等禁止文件
// 3. 没有超过 2 MB 的已跟踪大文件
import { execFileSync } from 'node:child_process';
import { readFileSync, statSync } from 'node:fs';
import path from 'node:path';
import JSON5 from 'json5';

const ROOT = path.resolve(import.meta.dirname, '..');
const MAX_BYTES = 2 * 1024 * 1024;
const FORBIDDEN = [
  /\.(p12|p7b|cer|csr|key|keystore|jks|hap|app)$/i,
  /(^|\/)local\.properties$/i,
  /(^|\/)oh_modules\//,
  /(^|\/)(build|\.hvigor|\.idea)\//
];

let files = [];
try {
  const raw = execFileSync('git', ['ls-files', '-z'], { cwd: ROOT, encoding: 'utf8' });
  files = raw.split('\0').filter(Boolean);
} catch (e) {
  console.error('check-repo: failed to list tracked files via git');
  console.error(e instanceof Error ? e.message : String(e));
  process.exit(1);
}

const errors = [];

for (const file of files) {
  if (FORBIDDEN.some((re) => re.test(file))) {
    errors.push(`forbidden file is tracked: ${file}`);
  }

  const fullPath = path.join(ROOT, file);
  let stat;
  try {
    stat = statSync(fullPath);
  } catch (e) {
    errors.push(`tracked file is missing on disk: ${file}`);
    continue;
  }
  if (stat.size > MAX_BYTES) {
    errors.push(`file exceeds ${MAX_BYTES} bytes (${stat.size}): ${file}`);
  }

  if (file.endsWith('.json') || file.endsWith('.json5')) {
    try {
      const text = readFileSync(fullPath, 'utf8');
      if (file.endsWith('.json')) {
        JSON.parse(text);
      } else {
        JSON5.parse(text);
      }
    } catch (e) {
      errors.push(`invalid ${path.extname(file)}: ${file}: ${e instanceof Error ? e.message : String(e)}`);
    }
  }
}

if (errors.length > 0) {
  console.error(`check-repo: ${errors.length} issue(s) found:`);
  for (const err of errors) {
    console.error(`- ${err}`);
  }
  process.exit(1);
}

console.log(`check-repo: OK (${files.length} tracked files checked)`);
