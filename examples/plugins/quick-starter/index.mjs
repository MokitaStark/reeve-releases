import { existsSync, lstatSync, realpathSync } from 'node:fs';
import { mkdir, readdir, writeFile } from 'node:fs/promises';
import path from 'node:path';

let runtimeState = {
  active: false,
  activatedAt: null,
  projectId: null,
  config: Object.create(null),
  sessionCache: new Map(),
  effectRegistered: false,
  disposedCount: 0,
};

/** 导出只读运行态诊断信息，便于单测验证 ctx.effect 自动资源回收行为。 */
export function getRuntimeDiagnostics() {
  return {
    active: runtimeState.active,
    activatedAt: runtimeState.activatedAt,
    projectId: runtimeState.projectId,
    cacheSize: runtimeState.sessionCache.size,
    effectRegistered: runtimeState.effectRegistered,
    disposedCount: runtimeState.disposedCount,
  };
}

/** 校验目标路径始终位于项目工作区之内，防止目录穿越与符号链接逃逸。 */
export function resolveInsideWorkspace(rootPath, subPath = '.') {
  const rawSub = String(subPath || '.');
  if (rawSub.includes('\0') || String(rootPath || '').includes('\0')) {
    throw new Error('路径包含非法空字节');
  }
  const base = path.resolve(rootPath || '.');
  const resolved = path.resolve(base, rawSub);
  const rel = path.relative(base, resolved);
  if (rel.startsWith('..') || path.isAbsolute(rel)) {
    throw new Error('不允许访问项目工作区之外的路径');
  }
  if (existsSync(base)) {
    const realRoot = realpathSync(base);
    let probe = resolved;
    while (probe && probe !== path.dirname(probe) && !existsSync(probe)) {
      try {
        if (lstatSync(probe).isSymbolicLink()) {
          throw new Error('不允许通过符号链接访问项目工作区之外的路径');
        }
      } catch (err) {
        if (err?.code !== 'ENOENT') throw err;
      }
      probe = path.dirname(probe);
    }
    if (existsSync(probe)) {
      const realProbe = realpathSync(probe);
      const relReal = path.relative(realRoot, realProbe);
      if (relReal.startsWith('..') || path.isAbsolute(relReal)) {
        throw new Error('不允许通过符号链接访问项目工作区之外的路径');
      }
    }
  }
  return { base, resolved, relative: rel || '.' };
}

/** 清理标题中的非法文件名字符。 */
export function sanitizeNoteFilename(title) {
  const raw = String(title || '').trim();
  const safe = raw.replace(/[<>:"/\\|?*\x00-\x1f]/g, '-').replace(/^\.+/, '').slice(0, 80);
  return (safe || 'note') + '.md';
}

function parseClampedInt(raw, fallback, min, max) {
  if (
    raw === null ||
    raw === undefined ||
    typeof raw === 'boolean' ||
    typeof raw === 'object' ||
    (typeof raw === 'string' && raw.trim() === '')
  ) {
    return fallback;
  }
  const num = Number(raw);
  if (!Number.isFinite(num)) return fallback;
  return Math.min(Math.max(Math.trunc(num), min), max);
}

function effectiveConfig(context) {
  const merged = {
    notesDir: '.reeve/notes',
    maxItems: 100,
    includeHidden: false,
    ...(runtimeState.config || {}),
    ...(context?.config && typeof context.config === 'object' ? context.config : {}),
  };
  return {
    notesDir: String(merged.notesDir || '.reeve/notes').trim() || '.reeve/notes',
    maxItems: parseClampedInt(merged.maxItems, 100, 10, 500),
    includeHidden: Boolean(merged.includeHidden),
  };
}

/** 启用插件时触发：示范使用 ctx.effect 注册可自动回收的运行时资源；禁止向 stdout 打印非 JSON 文本。 */
export async function activate(context) {
  const cfg = Object.create(null);
  if (context?.config && typeof context.config === 'object') {
    Object.assign(cfg, context.config);
  }
  const cache = new Map();
  runtimeState = {
    active: true,
    activatedAt: new Date().toISOString(),
    projectId: context?.project?.id || null,
    config: cfg,
    sessionCache: cache,
    effectRegistered: false,
    disposedCount: runtimeState.disposedCount,
  };

  // 推荐通过框架级 ctx.effect 登记清理钩子：插件关闭/热重载时由宿主按 LIFO 逆序自动回收
  if (typeof context?.effect === 'function') {
    runtimeState.effectRegistered = true;
    context.effect(() => {
      cache.set('session:startedAt', runtimeState.activatedAt);
      return () => {
        cache.clear();
        runtimeState.active = false;
        runtimeState.disposedCount += 1;
      };
    });
  }
}

/** 停用或退出插件时触发：用于关闭连接、定时器等资源（若使用 ctx.effect 仍可保留幂等兜底）。 */
export async function deactivate() {
  runtimeState.sessionCache.clear();
  runtimeState = {
    active: false,
    activatedAt: null,
    projectId: null,
    config: Object.create(null),
    sessionCache: new Map(),
    effectRegistered: false,
    disposedCount: runtimeState.disposedCount,
  };
}

export const tools = {
  async inspect_workspace(args = {}, context = {}) {
    const rootPath = context?.project?.rootPath;
    if (!rootPath) {
      throw new Error('缺少项目工作区路径 context.project.rootPath');
    }
    const cfg = effectiveConfig(context);
    const target = resolveInsideWorkspace(rootPath, args.subDir || '.');
    const entries = await readdir(target.resolved, { withFileTypes: true });
    const items = entries
      .filter((entry) => {
        if (entry.name === '.git' || entry.name === 'node_modules') return false;
        if (!cfg.includeHidden && entry.name.startsWith('.')) return false;
        return true;
      })
      .slice(0, cfg.maxItems)
      .map((entry) => ({
        name: entry.name,
        type: entry.isDirectory() ? 'dir' : 'file',
      }));
    runtimeState.sessionCache.set(`dir:${target.relative}`, items.length);
    return {
      projectId: context?.project?.id || '',
      directory: target.relative,
      count: items.length,
      maxItems: cfg.maxItems,
      items,
      activatedAt: runtimeState.activatedAt,
    };
  },

  async write_note(args = {}, context = {}) {
    const rootPath = context?.project?.rootPath;
    if (!rootPath) {
      throw new Error('缺少项目工作区路径 context.project.rootPath');
    }
    const cfg = effectiveConfig(context);
    const title = String(args.title || '').trim();
    const content = String(args.content || '');
    if (!title) {
      throw new Error('笔记标题 title 不能为空');
    }
    const notesDir = resolveInsideWorkspace(rootPath, cfg.notesDir).resolved;
    await mkdir(notesDir, { recursive: true });
    const noteName = sanitizeNoteFilename(title);
    const fileTarget = resolveInsideWorkspace(rootPath, path.join(cfg.notesDir, noteName));
    const filePath = fileTarget.resolved;
    try {
      if (lstatSync(filePath).isSymbolicLink()) {
        throw new Error('不允许向符号链接文件写入笔记');
      }
    } catch (err) {
      if (err?.code !== 'ENOENT') throw err;
    }
    await writeFile(filePath, `# ${title}\n\n${content}\n`, 'utf8');
    return {
      ok: true,
      path: path.relative(path.resolve(rootPath), filePath),
      title,
    };
  },
};
