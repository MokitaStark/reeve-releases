import { describe, expect, test } from 'bun:test';
import { readFileSync } from 'node:fs';
import path from 'node:path';

const FORBIDDEN_CONFIG_ACTIONS = new Set(['dispatch', 'call_tool']);
const ALLOWED_SLOTS = new Set([
  'conversation.composer.dock',
  'conversation.header.utilities',
  'conversation.starter',
  'conversation.message.footer',
  'main',
  'right_panel',
  'sidebar.nav',
]);
const GEOMETRY_TAGS = new Set(['path', 'rect', 'circle', 'ellipse', 'polygon', 'polyline', 'line']);

function walkView(node, depth = 1, stats = { nodes: 0, maxDepth: 0, actions: [] }) {
  if (!node || typeof node !== 'object') return stats;
  stats.nodes += 1;
  if (depth > stats.maxDepth) stats.maxDepth = depth;
  if (node.action && typeof node.action === 'object') {
    stats.actions.push(node.action);
  }
  if (Array.isArray(node.children)) {
    for (const child of node.children) {
      walkView(child, depth + 1, stats);
    }
  }
  return stats;
}

function getSvgAttr(attrs, name) {
  const m = attrs.match(new RegExp(`\\b${name}\\s*=\\s*("([^"]*)"|'([^']*)')`, 'i'));
  return m ? (m[2] ?? m[3] ?? '').trim() : null;
}

function isNonePaint(val) {
  if (val == null) return false;
  const v = val.trim().toLowerCase();
  return v === '' || v === 'none' || v === 'transparent';
}

describe('config-starter 零代码配置型插件校验', () => {
  const manifest = JSON.parse(readFileSync(path.join(import.meta.dir, 'reeve.plugin.json'), 'utf8'));

  test('清单满足 kind=config 契约与 contractVersion 要求', () => {
    expect(manifest.manifestVersion).toBe(1);
    expect(manifest.contractVersion).toBe(1);
    expect(manifest.id).toBe('config-starter');
    expect(manifest.kind).toBe('config');
    expect(typeof manifest.engines?.reeve).toBe('string');
    expect(manifest.engines.reeve.trim().length).toBeGreaterThan(0);
    expect(manifest.entry).toBeUndefined();
    expect(Array.isArray(manifest.permissions)).toBe(true);
    expect(manifest.permissions).toEqual([]);
    expect(Array.isArray(manifest.tools)).toBe(true);
    expect(manifest.tools).toEqual([]);
  });

  test('静态插槽结构合法且不触发需要 Worker 的 dispatch/call_tool 动作', () => {
    expect(Array.isArray(manifest.slots)).toBe(true);
    expect(manifest.slots.length).toBe(2);

    const seenIds = new Set();
    for (const slot of manifest.slots) {
      expect(ALLOWED_SLOTS.has(slot.slot)).toBe(true);
      expect(seenIds.has(slot.id)).toBe(false);
      seenIds.add(slot.id);
      expect(slot.view && typeof slot.view === 'object').toBe(true);

      const stats = walkView(slot.view);
      expect(stats.nodes).toBeGreaterThan(0);
      expect(stats.nodes).toBeLessThanOrEqual(80);
      expect(stats.maxDepth).toBeLessThanOrEqual(8);
      expect(stats.actions.length).toBeGreaterThan(0);

      for (const action of stats.actions) {
        expect(FORBIDDEN_CONFIG_ACTIONS.has(action.type)).toBe(false);
        if (action.type === 'insert_text') {
          expect(typeof action.text).toBe('string');
          expect(action.text.trim().length).toBeGreaterThan(0);
        }
      }
    }
  });

  test('skills 名称唯一、描述与正文内容完整', () => {
    expect(Array.isArray(manifest.skills)).toBe(true);
    expect(manifest.skills.length).toBe(2);

    const seenNames = new Set();
    for (const skill of manifest.skills) {
      expect(skill.name).toMatch(/^[a-z0-9][a-z0-9-]{1,63}$/);
      expect(seenNames.has(skill.name)).toBe(false);
      seenNames.add(skill.name);
      expect(typeof skill.description).toBe('string');
      expect(skill.description.trim().length).toBeGreaterThan(10);
      expect(typeof skill.content).toBe('string');
      expect(skill.content.trim().length).toBeGreaterThan(100);
    }
  });

  test('icon.svg 纯静态安全且不存在隐身几何图元', () => {
    const svg = readFileSync(path.join(import.meta.dir, manifest.icon), 'utf8');
    expect(svg).toContain('<svg');
    expect(svg).not.toMatch(/<script\b/i);
    expect(svg).not.toMatch(/\bon[a-z]+\s*=/i);
    expect(svg).not.toMatch(/javascript:/i);
    expect(svg).not.toMatch(/<foreignObject\b/i);
    // 允许标准 SVG 命名空间声明，禁止任何外部 HTTP(S) 资源引用
    const withoutXmlns = svg.replace(/\bxmlns\s*=\s*"http:\/\/www\.w3\.org\/2000\/svg"/gi, '');
    expect(withoutXmlns).not.toMatch(/https?:\/\//i);

    const tokenRe = /<\s*(\/?)\s*([a-zA-Z0-9:-]+)([^>]*?)(\/?)\s*>/g;
    const fillStack = ['currentColor'];
    const strokeStack = ['none'];
    let geometryCount = 0;
    let m;
    while ((m = tokenRe.exec(svg)) !== null) {
      const isClose = m[1] === '/';
      const tag = m[2].toLowerCase();
      const attrs = m[3] || '';
      const selfClose = m[4] === '/';
      if (isClose) {
        if (fillStack.length > 1) fillStack.pop();
        if (strokeStack.length > 1) strokeStack.pop();
        continue;
      }
      const ownFill = getSvgAttr(attrs, 'fill');
      const ownStroke = getSvgAttr(attrs, 'stroke');
      const effFill = ownFill !== null ? ownFill : fillStack[fillStack.length - 1];
      const effStroke = ownStroke !== null ? ownStroke : strokeStack[strokeStack.length - 1];

      if (GEOMETRY_TAGS.has(tag)) {
        geometryCount += 1;
        expect(isNonePaint(effFill) && isNonePaint(effStroke)).toBe(false);
      }
      if (!selfClose) {
        fillStack.push(effFill);
        strokeStack.push(effStroke);
      }
    }
    expect(geometryCount).toBeGreaterThan(0);
  });
});
