import { describe, expect, test } from 'bun:test';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { activate, deactivate, getRuntimeDiagnostics, resolveInsideWorkspace, tools } from './index.mjs';

const manifest = JSON.parse(readFileSync(new URL('./reeve.plugin.json', import.meta.url), 'utf8'));

describe('Reeve quick-starter 入门插件示例', () => {
  test('清单工具、契约版本、configSchema、图标与模块导出完全一致', () => {
    expect(manifest.manifestVersion).toBe(1);
    expect(manifest.contractVersion).toBe(1);
    expect(typeof manifest.engines?.reeve).toBe('string');
    expect(manifest.engines.reeve.trim().length).toBeGreaterThan(0);
    expect(manifest.icon).toBe('icon.svg');
    expect(Array.isArray(manifest.configSchema?.fields)).toBe(true);
    expect(manifest.configSchema.fields.map((f) => f.key)).toEqual(['notesDir', 'maxItems', 'includeHidden']);

    const svgRaw = readFileSync(new URL('./icon.svg', import.meta.url), 'utf8');
    expect(svgRaw).toContain('xmlns="http://www.w3.org/2000/svg"');
    expect(svgRaw).not.toMatch(/<script|<style|foreignObject|on[a-z]+\s*=/i);

    const manifestToolNames = manifest.tools.map((item) => item.name).sort();
    const exportedToolNames = Object.keys(tools).sort();
    expect(exportedToolNames).toEqual(manifestToolNames);

    // 校验双语 locale/zh.json 与 locale/en.json
    for (const lang of ['zh', 'en']) {
      const loc = JSON.parse(readFileSync(new URL(`./locale/${lang}.json`, import.meta.url), 'utf8'));
      expect(typeof loc.title).toBe('string');
      expect(loc.title.trim().length).toBeGreaterThan(0);
      expect(Buffer.byteLength(loc.title, 'utf8')).toBeLessThanOrEqual(120);
      expect(typeof loc.description).toBe('string');
      expect(Buffer.byteLength(loc.description, 'utf8')).toBeLessThanOrEqual(1000);
      expect(typeof loc.detail).toBe('string');
      expect(Buffer.byteLength(loc.detail, 'utf8')).toBeLessThanOrEqual(16 * 1024);
    }
  });

  test('严格阻止工作区路径穿越与空字节', () => {
    expect(() => resolveInsideWorkspace('/tmp/demo-project', '../secret')).toThrow();
    expect(() => resolveInsideWorkspace('/tmp/demo-project', 'src\0bad')).toThrow();
    expect(resolveInsideWorkspace('/tmp/demo-project', 'src').relative).toBe('src');
  });

  test('支持 activate、configSchema 参数生效、只读检查、写入笔记与 deactivate', async () => {
    const root = mkdtempSync(path.join(tmpdir(), 'reeve-starter-'));
    try {
      writeFileSync(path.join(root, 'README.md'), '# Demo\n', 'utf8');
      writeFileSync(path.join(root, '.editorconfig'), 'root = true\n', 'utf8');
      const cleanups = [];
      const ctx = {
        project: { id: 'proj_demo', rootPath: root },
        config: { notesDir: '.reeve/custom-notes', maxItems: 20, includeHidden: false },
        effect(fn) {
          const cleanup = fn();
          if (typeof cleanup === 'function') cleanups.push(cleanup);
          return () => {};
        },
      };
      await activate(ctx);
      expect(getRuntimeDiagnostics().effectRegistered).toBe(true);
      expect(getRuntimeDiagnostics().active).toBe(true);
      expect(getRuntimeDiagnostics().cacheSize).toBeGreaterThanOrEqual(1);

      const summary = await tools.inspect_workspace({}, ctx);
      expect(summary.projectId).toBe('proj_demo');
      expect(summary.maxItems).toBe(20);
      expect(summary.items.some((i) => i.name === 'README.md' && i.type === 'file')).toBe(true);
      expect(summary.items.some((i) => i.name === '.editorconfig')).toBe(false);
      expect(getRuntimeDiagnostics().cacheSize).toBeGreaterThanOrEqual(2);

      const withHidden = await tools.inspect_workspace({}, { ...ctx, config: { ...ctx.config, includeHidden: true } });
      expect(withHidden.items.some((i) => i.name === '.editorconfig')).toBe(true);

      const saved = await tools.write_note({ title: '架构笔记', content: '已完成 Worker IPC 联调。' }, ctx);
      expect(saved.ok).toBe(true);
      expect(saved.path).toBe(path.join('.reeve', 'custom-notes', '架构笔记.md'));
      const content = readFileSync(path.join(root, saved.path), 'utf8');
      expect(content).toContain('# 架构笔记');

      // 脏数字配置回退默认值 100（而非被 Number(null/"")=0 误钳制为 min=10）
      for (const dirty of [null, '', false, {}]) {
        const res = await tools.inspect_workspace({}, { ...ctx, config: { ...ctx.config, maxItems: dirty } });
        expect(res.maxItems).toBe(100);
      }

      // 阻断向指向工作区外的符号链接目标文件写入
      const outside = mkdtempSync(path.join(tmpdir(), 'reeve-starter-outside-'));
      try {
        const outsideTarget = path.join(outside, 'secret.md');
        writeFileSync(outsideTarget, 'ORIGINAL', 'utf8');
        const notesAbs = path.join(root, '.reeve', 'custom-notes');
        mkdirSync(notesAbs, { recursive: true });
        symlinkSync(outsideTarget, path.join(notesAbs, 'escape.md'));
        await expect(tools.write_note({ title: 'escape', content: 'OVERWRITE' }, ctx)).rejects.toThrow(/符号链接/);
        expect(readFileSync(outsideTarget, 'utf8')).toBe('ORIGINAL');
      } finally {
        rmSync(outside, { recursive: true, force: true });
      }

      const disposedBefore = getRuntimeDiagnostics().disposedCount;
      while (cleanups.length > 0) {
        await cleanups.pop()();
      }
      expect(getRuntimeDiagnostics().active).toBe(false);
      expect(getRuntimeDiagnostics().disposedCount).toBe(disposedBefore + 1);
      expect(getRuntimeDiagnostics().cacheSize).toBe(0);

      await deactivate();
    } finally {
      rmSync(root, { recursive: true, force: true });
    }
  });
});
