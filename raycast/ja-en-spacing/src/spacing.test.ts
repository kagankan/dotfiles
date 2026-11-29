import { strict as assert } from "node:assert";
import { describe, it } from "node:test";
import { insertSpaces } from "./spacing.ts";

describe("insertSpaces", () => {
  it("和文と英字の間に半角スペースが入る", () => {
    assert.equal(insertSpaces("MozkeyとMeltypeを試す"), "Mozkey と Meltype を試す");
  });

  it("和文と数字の間に半角スペースが入る", () => {
    assert.equal(insertSpaces("2026年11月29日に3つ"), "2026 年 11 月 29 日に 3 つ");
  });

  it("カタカナ、長音記号、漢字の繰り返し記号も和文として扱う", () => {
    assert.equal(insertSpaces("ユーザーID"), "ユーザー ID");
    assert.equal(insertSpaces("人々Aさん"), "人々 A さん");
    assert.equal(insertSpaces("〆A"), "〆 A");
    assert.equal(insertSpaces("ア゛A"), "ア゛ A");
  });

  it("半角カタカナと半角の長音記号・濁点も和文として扱う", () => {
    assert.equal(insertSpaces("ｻｰﾊﾞｰA"), "ｻｰﾊﾞｰ A");
    assert.equal(insertSpaces("ﾊﾞｸﾞA"), "ﾊﾞｸﾞ A");
  });

  it("すでにスペースがある箇所には重ねて入れない", () => {
    assert.equal(insertSpaces("Mozkey と Meltype"), "Mozkey と Meltype");
  });

  it("2 回かけても結果は変わらない", () => {
    const once = insertSpaces("詳細は`foo`とhttps://example.comを参照");
    assert.equal(insertSpaces(once), once);
  });

  it("全角の句読点や括弧と英数字の間には入らない", () => {
    assert.equal(insertSpaces("「Raycast」で、OKを押す。"), "「Raycast」で、OK を押す。");
    assert.equal(insertSpaces("（Ctrl+J）"), "（Ctrl+J）");
  });

  it("英数字どうしや記号の前後は変えない", () => {
    assert.equal(insertSpaces("Ctrl+Jを押す"), "Ctrl+J を押す");
    assert.equal(insertSpaces("v2.14.0です"), "v2.14.0 です");
  });

  it("インラインコードの中は変えず、前後の和文との間に入る", () => {
    assert.equal(insertSpaces("`mise bootstrap`で`日本語abc`を使う"), "`mise bootstrap` で `日本語abc` を使う");
  });

  it("コードブロックの中は変えない", () => {
    const text = "例:\n```\nconst a = \"あa\"\n```\n以上はOK";
    assert.equal(insertSpaces(text), "例:\n```\nconst a = \"あa\"\n```\n以上は OK");
  });

  it("URL の中は変えず、直前の和文との間に入る", () => {
    assert.equal(
      insertSpaces("詳細はhttps://ja.wikipedia.org/wiki/日本語 を参照"),
      "詳細は https://ja.wikipedia.org/wiki/日本語 を参照",
    );
  });

  it("URL の直後の全角の句読点や括弧で URL が終わり、その先は変換される", () => {
    assert.equal(insertSpaces("詳細はhttps://example.com。PRは3件"), "詳細は https://example.com。PR は 3 件");
    assert.equal(
      insertSpaces("（参考：https://example.com）とGitHubのPRを見る"),
      "（参考：https://example.com）と GitHub の PR を見る",
    );
  });

  it("山括弧で囲んだ URL は山括弧ごと変えず、前後の和文との間に入る", () => {
    assert.equal(insertSpaces("詳細は<https://example.com>とIssueを参照"), "詳細は <https://example.com> と Issue を参照");
    assert.equal(
      insertSpaces("<https://example.com/wiki/A（B版）>を参照"),
      "<https://example.com/wiki/A（B版）> を参照",
    );
  });

  it("閉じていない山括弧や HTML タグは、山括弧で囲んだ URL として扱わない", () => {
    assert.equal(insertSpaces("詳細は<https://example.com を参照"), "詳細は<https://example.com を参照");
    assert.equal(
      insertSpaces("リンクは<a href=\"https://example.com\">ここ</a>です"),
      "リンクは<a href=\"https://example.com\">ここ</a>です",
    );
  });

  it("URL の直後に区切りなしで続く文字は、次の空白まで変えない", () => {
    assert.equal(insertSpaces("https://example.comを参照してGitHubに書く"), "https://example.comを参照してGitHubに書く");
  });

  it("全角英数字は英数字として扱わない", () => {
    assert.equal(insertSpaces("ＡＢＣとabc"), "ＡＢＣと abc");
  });
});
