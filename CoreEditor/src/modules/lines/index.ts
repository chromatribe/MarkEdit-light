import { Line } from '@codemirror/state';
import { almostEqual, getFontSizeValue } from '../../common/utils';

export function linesWithRange(from: number, to: number) {
  const editor = window.editor;
  const doc = editor.state.doc;

  const lines: Line[] = [];
  const start = doc.lineAt(from).number;
  const end = doc.lineAt(to).number;

  for (let ln = start; ln <= end; ++ln) {
    lines.push(doc.line(ln));
  }

  return lines;
}

export function getVisibleLines() {
  const ranges = window.editor.visibleRanges;
  const lines = ranges.map(({ from, to }) => linesWithRange(from, to)).flat();
  return lines;
}

export function getLineElement(pos: number): HTMLElement | null {
  let node: Node | null = window.editor.domAtPos(pos).node;
  while (node && !(node instanceof HTMLElement && node.classList.contains('cm-line'))) {
    node = node.parentNode;
  }

  return node;
}

export function adjustActiveLineGutter() {
  if (!window.config.showLineNumbers) {
    return;
  }

  const { selection, doc } = window.editor.state;
  const { from: lineFrom, number: lineNumber } = doc.lineAt(selection.main.from);
  const lineElement = getLineElement(lineFrom);
  if (lineElement === null) {
    return;
  }

  let gutterElement: HTMLElement | null = null;
  for (const element of document.querySelectorAll('.cm-lineNumbers .cm-gutterElement')) {
    if (Number(element.textContent) === lineNumber) {
      gutterElement = element as HTMLElement;
      break;
    }
  }

  if (gutterElement !== null) {
    const height = lineElement.getBoundingClientRect().height;
    gutterElement.style.height = `${height}px`;
  }
}

export function adjustGutterPositions(className: 'lineNumbers' | 'gutterHover' = 'lineNumbers') {
  if (!window.config.showLineNumbers) {
    return;
  }

  const gutterElements = queryGutters(`.cm-${className} .cm-gutterElement`);
  if (gutterElements.length === 0) {
    return;
  }

  const configFontSize = window.config.fontSize;

  // Use visible lines instead of querySelectorAll to avoid scanning the entire DOM.
  // CodeMirror virtualizes the DOM, so querySelectorAll would only return visible lines anyway,
  // but iterating over known visible lines is more intentional and potentially faster.
  const visibleLines = getVisibleLines();

  visibleLines.forEach(line => {
    const lineEl = getLineElement(line.from);
    if (lineEl?.classList.contains('cm-md-header') !== true) {
      return;
    }

    const { fontSize } = getComputedStyle(lineEl);
    if (almostEqual(getFontSizeValue(fontSize), configFontSize)) {
      return;
    }

    const lineRect = lineEl.getBoundingClientRect();
    adjustGutter(findGutter(gutterElements, lineRect), fontSize);
  });
}

function findGutter(elements: HTMLElement[], anchor: DOMRect) {
  const middle = (anchor.bottom + anchor.top) * 0.5;
  for (const element of elements) {
    const rect = element.getBoundingClientRect();
    if (rect.top < middle && rect.bottom > middle) {
      return element;
    }
  }
  return undefined;
}

function queryGutters(selector: string) {
  const elements: HTMLElement[] = [];
  document.querySelectorAll(selector).forEach(element => {
    const htmlElement = element as HTMLElement;
    htmlElement.style.paddingTop = '';
    elements.push(htmlElement);
  });
  return elements;
}

function adjustGutter(element: HTMLElement | undefined, targetFontSize: string) {
  if (element === undefined) {
    return;
  }

  const { fontSize, fontFamily } = getComputedStyle(element);
  const paddingTop = getHeightDiff((element.textContent as string | null) ?? '', targetFontSize, fontSize, fontFamily);
  element.style.paddingTop = `${paddingTop}px`;
}

function getHeightDiff(text: string, targetFontSize: string, baseFontSize: string, fontFamily: string) {
  const targetHeight = measureHeight(text, `${targetFontSize} ${fontFamily}`);
  const baseHeight = measureHeight(text, `${baseFontSize} ${fontFamily}`);
  return targetHeight - baseHeight;
}

function measureHeight(text: string, font: string) {
  const key = text + font;
  const cachedValue = storage.cachedHeights[key];
  if (cachedValue) {
    return cachedValue;
  }

  const context = canvas.getContext('2d') as CanvasRenderingContext2D;
  context.font = font;

  const metrics = context.measureText(text);
  const height = metrics.actualBoundingBoxAscent + metrics.actualBoundingBoxDescent;

  storage.cachedHeights[key] = height;
  return height;
}

const canvas = document.createElement('canvas');

const storage: {
  cachedHeights: { [key: string]: number };
} = {
  cachedHeights: {},
};
