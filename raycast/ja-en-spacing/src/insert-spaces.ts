import { Clipboard, getSelectedText, showHUD } from "@raycast/api";
import { insertSpaces } from "./spacing.ts";

export default async function Command() {
  let selected: string;
  try {
    selected = await getSelectedText();
  } catch {
    await showHUD("選択したテキストを取得できませんでした");
    return;
  }

  const spaced = insertSpaces(selected);
  // プレーンテキストで貼り直すと、リッチテキストの入力欄では書式やリンクが失われうる。変わらないときは貼り直さない
  if (spaced === selected) {
    await showHUD("スペースを入れる箇所はありません");
    return;
  }
  await Clipboard.paste(spaced);
}
