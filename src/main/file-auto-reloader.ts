export interface LoadedFile {
  filePath: string;
  content: string;
}

interface FileStats {
  size: number;
}

interface WatchHandle {
  close: () => void;
  on?: (event: 'error', listener: (error: unknown) => void) => unknown;
}

interface ReadFileDependencies {
  readFile: (filePath: string, encoding: BufferEncoding) => Promise<string>;
  statSync: (filePath: string) => FileStats;
}

interface FileAutoReloaderDependencies extends ReadFileDependencies {
  watch: (
    path: string,
    listener: (eventType: string, filename: string | Buffer | null) => void,
  ) => WatchHandle;
  onReload: (loadedFile: LoadedFile) => void;
  onError?: (error: unknown) => void;
  debounceMs?: number;
  setTimeout?: typeof globalThis.setTimeout;
  clearTimeout?: typeof globalThis.clearTimeout;
}

const MAX_FILE_SIZE = 10 * 1024 * 1024;
const DEFAULT_DEBOUNCE_MS = 150;

const splitPath = (filePath: string): { directory: string; filename: string } => {
  const lastSeparatorIndex = Math.max(
    filePath.lastIndexOf('/'),
    filePath.lastIndexOf('\\'),
  );

  if (lastSeparatorIndex === -1) {
    return { directory: '.', filename: filePath };
  }

  const hasWindowsDriveRoot =
    lastSeparatorIndex === 2 && /^[A-Za-z]:[\\/]/.test(filePath);
  const directory =
    filePath.slice(
      0,
      hasWindowsDriveRoot ? lastSeparatorIndex + 1 : lastSeparatorIndex,
    ) ||
    filePath[0];
  const filename = filePath.slice(lastSeparatorIndex + 1);
  return { directory, filename };
};

/**
 * Read a disk-backed file while enforcing the viewer's file size limit.
 */
export async function readOpenedFile(
  filePath: string,
  dependencies: ReadFileDependencies,
): Promise<LoadedFile> {
  const stats = dependencies.statSync(filePath);

  if (stats.size > MAX_FILE_SIZE) {
    throw new Error('File is too large (max 10MB)');
  }

  const content = await dependencies.readFile(filePath, 'utf-8');
  return { filePath, content };
}

/**
 * Watch the directory containing the current file and emit debounced reloads.
 */
export function createFileAutoReloader(
  dependencies: FileAutoReloaderDependencies,
): {
  watchFile: (filePath: string) => void;
  stopWatching: () => void;
} {
  const setTimeout = dependencies.setTimeout ?? globalThis.setTimeout;
  const clearTimeout = dependencies.clearTimeout ?? globalThis.clearTimeout;
  const debounceMs = dependencies.debounceMs ?? DEFAULT_DEBOUNCE_MS;

  let watcher: WatchHandle | null = null;
  let watchedFilePath: string | null = null;
  let reloadTimer: ReturnType<typeof globalThis.setTimeout> | null = null;

  const clearReloadTimer = (): void => {
    if (reloadTimer !== null) {
      clearTimeout(reloadTimer);
      reloadTimer = null;
    }
  };

  const stopWatching = (): void => {
    clearReloadTimer();
    watcher?.close();
    watcher = null;
    watchedFilePath = null;
  };

  const queueReload = (filePath: string): void => {
    clearReloadTimer();
    reloadTimer = setTimeout(() => {
      void readOpenedFile(filePath, dependencies)
        .then((loadedFile) => {
          if (watchedFilePath === filePath) {
            dependencies.onReload(loadedFile);
          }
        })
        .catch((error: unknown) => {
          if (watchedFilePath === filePath) {
            dependencies.onError?.(error);
          }
        });
    }, debounceMs);
  };

  const watchFile = (filePath: string): void => {
    stopWatching();
    watchedFilePath = filePath;

    const { directory: watchedDirectory, filename: watchedFilename } =
      splitPath(filePath);

    watcher = dependencies.watch(
      watchedDirectory,
      (eventType, changedFilename) => {
        if (eventType !== 'change' && eventType !== 'rename') {
          return;
        }

        if (
          changedFilename !== null &&
          changedFilename.toString() !== watchedFilename
        ) {
          return;
        }

        queueReload(filePath);
      },
    );

    watcher.on?.('error', (error) => {
      dependencies.onError?.(error);
    });
  };

  return {
    watchFile,
    stopWatching,
  };
}
