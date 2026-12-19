import { defineConfig } from 'vitest/config';
import { transformWithEsbuild } from 'vite';
import fs from 'node:fs';
import path from 'node:path';

/**
 * 让 Vitest 可以直接加载纯逻辑的 .ets 文件（Models.ets / Tokens.ets 不依赖 ArkUI）。
 * 只做语法剥离与相对路径补全，不模拟 ArkTS 运行时。
 */
function etsPlugin() {
  return {
    name: 'lito-ets',
    enforce: 'pre',
    resolveId(source, importer) {
      if (!importer || !source.startsWith('.')) {
        return null;
      }
      const cleanImporter = importer.split('?')[0];
      if (!cleanImporter.endsWith('.ets') || path.extname(source)) {
        return null;
      }
      const base = path.resolve(path.dirname(cleanImporter), source);
      if (fs.existsSync(base + '.ets')) {
        return base + '.ets';
      }
      return null;
    },
    load(id) {
      if (id.endsWith('.ets')) {
        return fs.readFileSync(id, 'utf8');
      }
      return null;
    },
    async transform(code, id) {
      if (!id.endsWith('.ets')) {
        return null;
      }
      const result = await transformWithEsbuild(code, id + '.ts', {
        loader: 'ts',
        tsconfigRaw: {
          compilerOptions: {
            experimentalDecorators: true,
            useDefineForClassFields: false
          }
        }
      });
      return { code: result.code, map: result.map };
    }
  };
}

export default defineConfig({
  plugins: [etsPlugin()],
  test: {
    include: ['tests/**/*.test.ts'],
    environment: 'node'
  }
});
