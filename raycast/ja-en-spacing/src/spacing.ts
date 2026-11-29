// 長音記号（ー、ｰ）、〆、濁点・半濁点（゛゜ﾞﾟ）は Unicode の Script が Common のため、\p{sc=...} に含まれない。個別に足す
const JA = "[\\p{sc=Hiragana}\\p{sc=Katakana}\\p{sc=Han}ー〆゛゜ｰﾞﾟ]";
const ALNUM = "[A-Za-z0-9]";

const BOUNDARY = new RegExp(`(?<=${JA})(?=${ALNUM})|(?<=${ALNUM})(?=${JA})`, "gu");
const ENDS_WITH_JA = new RegExp(`${JA}$`, "u");
const STARTS_WITH_JA = new RegExp(`^${JA}`, "u");

// 山括弧で囲んだ URL は終わりがはっきりしているため、山括弧ごと 1 つのかたまりとし、中の文字は問わない。
// 囲んでいない URL に和文の文字を含めているのは、パスに和文を含む URL にスペースを入れて壊さないため。
// 代わりに、URL の直後に空白や全角の句読点・括弧なしで続く文字は、次の区切りまで書き換えない
const PROTECTED =
  /(```[\s\S]*?```|`[^`\n]+`|<https?:\/\/[^\s<>]+>|https?:\/\/[^\s<>、。，．「」『』（）［］【】！？：；]+)/u;

/** 和文と英数字の間に半角スペースを入れる。コードと URL の中は書き換えない */
export function insertSpaces(text: string): string {
  // split にキャプチャ付きの正規表現を渡しているため、添字が奇数の要素が PROTECTED に一致した部分になる
  const parts = text.split(PROTECTED);
  let result = "";
  parts.forEach((part, i) => {
    if (i % 2 === 0) {
      result += part.replace(BOUNDARY, " ");
      return;
    }
    if (ENDS_WITH_JA.test(result)) result += " ";
    result += part;
    if (STARTS_WITH_JA.test(parts[i + 1])) result += " ";
  });
  return result;
}
