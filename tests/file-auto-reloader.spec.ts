// @vitest-environment node

import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { FSWatcher } from 'fs';
import { createFileAutoReloader } from '../src/main/file-auto-reloader';

describe('createFileAutoReloader', () => {
  beforeEach(() => {
    vi.useFakeTimers();
  });

  afterEach(() => {
    vi.useRealTimers();
    vi.restoreAllMocks();
  });

  it('reloads the watched file after a filesystem change event', async () => {
    let changeHandler:
      | ((eventType: string, filename: string | Buffer | null) => void)
      | undefined;
    const close = vi.fn();
    const watch = vi.fn((_filePath: string, handler: typeof changeHandler) => {
      changeHandler = handler;
      return { close } as unknown as FSWatcher;
    });
    const readFile = vi.fn().mockResolvedValue('# Updated externally');
    const statSync = vi.fn().mockReturnValue({ size: 128 });
    const onReload = vi.fn();

    const reloader = createFileAutoReloader({
      watch,
      readFile,
      statSync,
      onReload,
      debounceMs: 25,
    });

    reloader.watchFile('/tmp/example.md');
    changeHandler?.('change', 'example.md');
    await vi.advanceTimersByTimeAsync(25);

    expect(readFile).toHaveBeenCalledWith('/tmp/example.md', 'utf-8');
    expect(onReload).toHaveBeenCalledWith({
      filePath: '/tmp/example.md',
      content: '# Updated externally',
    });
  });

  it('closes the previous watcher before switching to a new file', () => {
    const closers: Array<ReturnType<typeof vi.fn>> = [];
    const watch = vi.fn(() => {
      const close = vi.fn();
      closers.push(close);
      return { close } as unknown as FSWatcher;
    });

    const reloader = createFileAutoReloader({
      watch,
      readFile: vi.fn(),
      statSync: vi.fn().mockReturnValue({ size: 128 }),
      onReload: vi.fn(),
      debounceMs: 25,
    });

    reloader.watchFile('/tmp/first.md');
    reloader.watchFile('/tmp/second.md');

    expect(closers).toHaveLength(2);
    expect(closers[0]).toHaveBeenCalledTimes(1);
    expect(closers[1]).not.toHaveBeenCalled();
  });

  it('watches the drive root correctly for Windows-style paths', () => {
    const watch = vi.fn(() => ({ close: vi.fn() }));
    const reloader = createFileAutoReloader({
      watch,
      readFile: vi.fn(),
      statSync: vi.fn().mockReturnValue({ size: 128 }),
      onReload: vi.fn(),
      debounceMs: 25,
    });

    reloader.watchFile('C:\\notes.md');

    expect(watch).toHaveBeenCalledWith(
      'C:\\',
      expect.any(Function),
    );
  });
});
