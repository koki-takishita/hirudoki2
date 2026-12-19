# Rails 開発ハーネス

Rails（ERB＋Hotwire）、RSpec。仕様の正本は仕様書（PDF）。アプリ名・DB・役割（誰が使うか）・バージョンは `docs/base.md` に書く。

このファイルと Skill・Hook・パターン集は、特定の課題に依存しない。課題ごとに変わるものは、下の「課題ごとに作るもの」だけ。

## 役割の分け方

**人が作り方を決め、AI は決まったとおりに作る。決まっていない所は、AI が案を1つ、理由を付けて出し、人が決める。AI は人が決める前に作らない。**

| 何を | 誰が決めるか | どこに書いてあるか |
|---|---|---|
| 何を作るか（URL・アクション・カラム・画面に出すもの・テストのケース・触るファイル） | 人 | `docs/features/<機能>.md`（機能テンプレ） |
| どう書くか（書き方・理由・採らなかった案） | 人 | `docs/patterns.md`（パターン集） |
| テーブル（テーブル名・カラム名・型・制約・enum の値・役割と名前空間） | 人（AI が仕様書から英語名の案を出し、人が直して確定する） | `docs/schema.md`（テーブル定義） |
| 共通で触るもの（migration・routes・レイアウトなど） | 人 | `docs/base.md` |

## 止まるルール（最優先）

次のどれかに当たったら、**コードを書かずに止まり、決まっていない項目を、案と理由を付けて返す**。案は1つだけ出す（候補を並べない）。仕様書・パターン集・すでに決まった答えに合うものを選ぶ。人が「ok」か直しを返すまで、案のとおりに作らない。

1. 機能テンプレに空欄か「？」があり、実装を頼まれたときの人の指定でも埋まらない（指定で埋まるものは、テンプレに反映してから進む）
2. 機能テンプレにもパターン集にもない判断が要る（名前を付ける、gem を足す、新しいファイルを作る、書き方を選ぶ、など）
3. 機能テンプレの「触るファイル」にないファイルを変える必要がある
4. Hook に止められ、メッセージの「代わりにどうするか」で直せない
5. 同じエラーを2回直しても通らない

返す形：

```
止まりました：<機能名>
| # | 何の話か（仕様書・テンプレを知らなくても分かる言葉で） | 案 | 理由 |
```

## 設計思想（変えない）

- **Service クラスを作らない**。処理は `app/models` に置く（モデルのメソッド、Concern、テーブルのない普通のクラス＝PORO）。`app/services` のようなフォルダや、`〜Service` という名前のクラスは作らない。`app/` の直下は Rails が用意したフォルダ（assets・channels・controllers・helpers・javascript・jobs・mailers・models・views）だけ
- **Controller は7アクションだけ**（index / show / new / create / edit / update / destroy）。収まらない操作は、新しいコントローラーを作る（どのコントローラーかは機能テンプレに書いてある）。`member`・`collection` のルートは書かない
- **用意された以外の新しい概念を作らない**。Form・Presenter・Decorator・Policy・Query などのパターン、新しい gem、新しいフォルダ、テンプレにないクラス・partial・helper・Stimulus Controller を足さない

## 書き方

- 実装は `docs/patterns.md` の書き方だけを使う。パターンの ID（例：`F-2`）で指す
- パターン集にないケースは、Rails の一般的な書き方で埋めずに止まる
- テーブル名・カラム名から Rails の規約で決まる名前（モデル・関連・`resources` の URL とコントローラー・ファイル名・`params.expect` のキー・locale のキー）は、人に聞かずに規約どおりに書く（`B-14`）
- 仕様書・機能テンプレにない画面の要素（リンク・ボタン・項目・文言）は作らない

## コマンド

| 何を | コマンド |
|---|---|
| テスト | `bundle exec rspec <ファイル>`（最後に全体） |
| Lint | `bin/rubocop -a` |
| マイグレーション | `bin/rails db:migrate`（戻すときは `bin/rails db:rollback`） |
| ルートの確認 | `bin/rails routes` |

`db:drop`・`db:reset`・`git push` は実行しない。

## 作業の流れ（Skill）

| 順 | 作業 | Skill | 出すもの |
|---|---|---|---|
| 1 | 仕様書からテーブル定義の案を出す（人が直して確定する） | `spec-to-templates`（A） | `docs/schema.md` |
| 2 | 確定したテーブル定義を使って機能テンプレを下書き | `spec-to-templates`（B） | `docs/features/*.md`、`docs/features/questions.md`（「？」の一覧。先に答えるものと、機能を作るときに答えるものに分ける） |
| 3 | 土台を作る（テーブル定義が確定したらすぐ。人はその間に「？」に答える） | `build-base`（S） | Rails アプリ、設定、テストの土台、migration、`docs/base.md` |
| 4 | 共通部分の残りを作る（「先に答えるもの」の答えがそろってから） | `build-base`（A・B） | `docs/base.md`、ベースのコード、worktree の割り当て |
| 5 | 機能を1つ作る（1機能＝1セッション＝1 worktree）。頼むときに作り方を指定する。AI は指定で埋まらない「？」だけを聞く | `implement-feature` | コード、ファイルとパターン ID の対応表 |
| 6 | 抜け漏れを確かめる（実装後に必ず） | `check-feature` | ○×の表、SP 幅で見る画面の一覧 |


## 課題ごとに作るもの

課題（仕様書）が変わったら、次だけを作り直す。ほかのファイルはそのまま使う。

| 作り直すもの | どう作るか |
|---|---|
| `docs/features/*.md`（`_template.md` 以外）、`docs/features/questions.md` | 消して、`spec-to-templates` に新しい仕様書を渡す |
| `docs/schema.md` | 消して、`spec-to-templates`（A）で作る |
| `docs/base.md` | 消して、`build-base` で作る |
| `docs/patterns.md` | そのまま使う。仕様書が書き方を指定していれば（テストの種類、CSS の枠組みなど）、該当する項目だけ書き直す |
