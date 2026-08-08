import { isReleaseMode } from './utils';

export const logger = {
  debug: (...args: unknown[]) => {
    if (!isReleaseMode) {
      console.debug(...args);
    }
  },
  info: (...args: unknown[]) => {
    if (!isReleaseMode) {
      console.info(...args);
    }
  },
  warn: (...args: unknown[]) => {
    console.warn(...args);
  },
  error: (...args: unknown[]) => {
    console.error(...args);
  },
};
