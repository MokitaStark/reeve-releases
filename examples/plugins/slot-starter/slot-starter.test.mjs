import { describe, expect, test } from 'bun:test';
import { readFileSync } from 'node:fs';
import { activate, deactivate, onSlotAction, renderSlot, slots, tools } from './index.mjs';

const manifest = JSON.parse(readFileSync(new URL('./reeve.plugin.json', import.meta.url), 'utf8'));

describe('Reeve slot-starter 全插槽示例插件', () => {
  test('清单声明覆盖全部 7 个标准插槽、契约版本、configSchema 与模块导出对应处理器', () => {
    expect(manifest.manifestVersion).toBe(1);
    expect(manifest.contractVersion).toBe(1);
    expect(typeof manifest.engines?.reeve).toBe('string');
    expect(manifest.engines.reeve.trim().length).toBeGreaterThan(0);
    expect(manifest.configSchema?.fields?.map((f) => f.key)).toEqual(['defaultNote', 'maxSnippets', 'badgeTone']);
    const locations = manifest.slots.map((s) => s.slot);
    expect(locations).toEqual([
      'conversation.composer.dock',
      'conversation.header.utilities',
      'main',
      'sidebar.nav',
      'right_panel',
      'conversation.starter',
      'conversation.message.footer',
    ]);
    for (const s of manifest.slots) {
      expect(typeof slots[s.id]?.render).toBe('function');
      expect(typeof slots[s.id]?.action).toBe('function');
    }
    expect(typeof tools.slot_starter_status).toBe('function');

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

  test('renderSlot 返回合规宣言式 UI 树与 SVG 节点', async () => {
    await activate({});
    const dock = await renderSlot('composer-quickbar', {
      projectName: '示例项目',
      conversationMode: 'create',
      config: { badgeTone: 'success' },
    });
    expect(dock.view?.type).toBe('row');
    expect(dock.view?.children.some((c) => c.type === 'badge' && c.tone === 'success')).toBe(true);
    expect(dock.view?.children.some((c) => c.type === 'svg' && String(c.svg).includes('<svg'))).toBe(true);

    const main = await renderSlot('workspace', { projectName: '示例项目', conversationMode: 'create' });
    expect(main.view?.type).toBe('column');
    expect(main.badgeText).toBe('2');

    const status = await tools.slot_starter_status({}, { projectName: '示例项目' });
    expect(status.ok).toBe(true);
    expect(status.supportedSlots.length).toBe(7);
    await deactivate();
  });

  test('onSlotAction 支持新增条目、切换状态、回填输入框与收藏消息', async () => {
    const added = await onSlotAction('workspace', 'add_idea', {}, { state: { draftIdea: '新插件创意' } });
    expect(added.state.ideas.some((i) => i.title === '新插件创意')).toBe(true);
    expect(added.state.draftIdea).toBe('');
    expect(added.toast).toContain('已添加');

    const inserted = await onSlotAction('quick-notes', 'insert_note', {}, { state: { noteText: '检查安全边界' } });
    expect(inserted.insertText).toBe('检查安全边界');

    const pinned = await onSlotAction(
      'message-pin',
      'collect_message',
      { messageId: 'm1', conversationId: 'c1', content: '这是助手生成的结构化方案总结' },
      {},
    );
    expect(pinned.toast).toContain('共 1 条');

    // 验证 activate 缓存配置可被后续无 config 的 renderSlot 继承，且脏数字 maxSnippets 回退默认值 3
    for (let i = 2; i <= 5; i += 1) {
      await onSlotAction('message-pin', 'collect_message', { messageId: `m${i}`, content: `片段 ${i}` }, {});
    }
    await activate({ config: { badgeTone: 'warning', defaultNote: '来自 activate 的默认便签' } });
    const dockFromActivate = await renderSlot('composer-quickbar', { projectName: '示例项目' });
    expect(dockFromActivate.view?.children.some((c) => c.type === 'badge' && c.tone === 'warning')).toBe(true);
    const notesFromActivate = await renderSlot('quick-notes', { projectName: '示例项目' });
    expect(notesFromActivate.state.noteText).toBe('来自 activate 的默认便签');

    for (const dirty of [null, '', false, {}]) {
      const ws = await renderSlot('workspace', { config: { maxSnippets: dirty } });
      const collapsible = ws.view.children.find((c) => c.type === 'collapsible');
      expect(collapsible.children.length).toBe(3);
    }
    await deactivate();
  });
});
