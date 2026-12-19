// 校验 PR 标题是否符合 Conventional Commits（供 GitHub Actions 调用）
// 用法：PR_TITLE="fix(web): ..." node tools/check-pr-title.mjs
const title = (process.env.PR_TITLE ?? '').trim();
const pattern = /^(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)(\([a-z0-9][a-z0-9-]*\))?!?: \S.*/;

if (title.length === 0) {
  console.error('PR_TITLE is empty; expected a Conventional Commits title.');
  process.exit(1);
}

if (!pattern.test(title)) {
  console.error(`Invalid PR title: ${title}`);
  console.error('Expected: <type>(<scope>): <subject>');
  console.error('Types: feat, fix, docs, style, refactor, perf, test, build, ci, chore, revert');
  console.error('Example: fix(web): handle onWindowNew via setWebController');
  process.exit(1);
}

console.log(`PR title OK: ${title}`);
