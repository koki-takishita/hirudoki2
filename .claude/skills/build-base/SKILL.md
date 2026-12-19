---
name: build-base
description: 全機能のテンプレから、共通で触るもの（migration、モデルの関連、routes、レイアウト、ヘッダー・サイドバーの SP 時の形、ブレークポイント、共通 partial、Gemfile、locale）を先にまとめて作り、機能ごとの git worktree と進める順番を決める。土台（Rails アプリ・設定・テストの土台・migration）は、テーブル定義が確定したらすぐ作り、残りは「先に答えるもの」の答えがそろってから作る。「rails new して」「土台を作って」「テーブルを作って」「ベースを作って」「並列開発の準備をして」と頼まれたときに使う。
---

# ベース作り（並列開発の準備）

各機能を別の worktree で並列に進めると、複数の機能が同じファイル（`db/schema.rb`・`config/routes.rb`・レイアウト・`ja.yml`・`Gemfile`）を触ってぶつかる。そこで、**共通で触るものを先に main に全部作り**、機能のブランチはそれらを触らないようにする。

3段階で進める。

| 段階 | 作るもの | 要るもの |
|---|---|---|
| S. 土台 | Rails アプリ、Gemfile、設定、DB、テストの土台、migration、本番と CI | アプリ名と、確定した `docs/schema.md` だけ |
| A. 計画 | `docs/base.md` の残り（関連・routes・役割・レイアウト・共通 partial・locale・進める順番） | `questions.md` の「機能の分け方」「先に答えるもの」の答え |
| B. 残りを作る | A で計画したもの、worktree | `docs/base.md` に「？」が無いこと |

S は、人が質問に答えるのを待たずに始める。人は、S を作っている間に `questions.md` に答える。

## S. 土台を先に作る

### S-1. 入口の確認

1. アプリ名（英小文字とアンダースコア）が渡されているか。無ければ、それだけを聞いて止まる
2. `docs/schema.md` の状態が「確定」で、「？」が無いか。違えば、それを返して止まる
3. `questions.md` の答えは見ない（S には要らない）

### S-2. 作る（main の上で）

`docs/base.md` を作り、状態を「土台まで作成済み（YYYY/MM/DD）」にして、「1. Rails アプリ」「2. Gemfile」「3. migration」「10. テストの土台」「11. worktree の DB」だけを書く（ほかの節は見出しだけ置き、「A で書く」とする）。画像を使うかは、`docs/schema.md` に Active Storage の添付があるかで決める。

B-2 の表のうち、順 1〜5 と 12 を、その表のとおりに作る。

- migration は `docs/schema.md` から作る。表にあるカラム・制約だけを書き、足さない（外部キーは B-5）。テーブルを作る順は、外部キーの向きから決める
- モデルのファイル・ファクトリ・routes・Controller・レイアウトは、ここでは作らない（B で作る）

### S-3. 確かめて報告する

1. `bundle exec rspec`・`bin/rubocop` が通る。`bin/rails db:migrate` → `db:rollback STEP=<数>` → `db:migrate` で往復できる
2. `db/schema.rb` を `docs/schema.md` と突き合わせ、テーブル・カラム・型・NULL・既定値・制約が同じことを確かめる。違いがあれば、直さずに挙げる
3. 作ったファイルの一覧を `docs/base.md` の末尾に「## 13. ベースで作ったファイル」として書く
4. 報告して止まる：作ったもの、確かめた結果、コミットしてよいか。残りの A・B に要る答え（`questions.md` の「機能の分け方」「先に答えるもの」のうち、まだ空のもの）

## A. ベースの計画を書く

### A-1. 入口の確認

1. `docs/features/*.md`（`_template.md`・`questions.md` を除く）を全部読む
2. `docs/schema.md` が無い・状態が「確定」でない・「？」があるときは、それを返して止まる
3. ベースに効く「？」が残っていれば、機能名と番号を返して止まる。ベースに効くのは、`docs/features/questions.md` の「機能の分け方」「先に答えるもの」と、各テンプレの「1. URL / routes」「3. model／カラム・関連」「7. 依存する機能」の「？」。そのほかの節の「？」（文言・画面の項目・バリデーションの数など）は、機能を作るときに人が指定するので、残っていてよい

### A-2. 全テンプレから集める

| 集めるもの | どこから | まとめ方 |
|---|---|---|
| テーブル・カラム・制約 | `docs/schema.md`（正本） | そのまま使う。各テンプレの「3. model／カラム」が `docs/schema.md` と食い違えば「？」 |
| モデルの関連 | 「3. model／関連」 | モデルごとに。両側（`belongs_to` と `has_many`）が揃っていなければ「？」 |
| routes | 「1. URL / routes」 | `config/routes.rb` の全体を1つのコードブロックに。URL・コントローラー名が食い違えば「？」 |
| 共通 partial・CSS の部品 | 「4. views」の「使う共通 partial・CSS の部品」 | 2つ以上の機能が使うもの |
| locale | 「3. model」の項目名・エラーメッセージ、enum の表示名 | `ja.yml` のキーごとに |
| 役割とログインの確認 | 「1. URL / routes」の「ログイン」に出てくる役割の名前 | 役割ごとに、モデル・名前空間・ログインを確かめる Controller。仕様書から決まらなければ「？」 |
| 依存 | 「7. 依存する機能」 | 進める順番（下の A-4） |

### A-3. `docs/base.md` を書く

次の節で書く。テンプレから決まらないものは、案を1つ書き、頭に「【案】」と付ける（理由を括弧で添える）。候補は並べない。人が「ok」か直しを返したら、「【案】」を外す。

```markdown
# ベース

- 状態：土台まで作成済み（YYYY/MM/DD） ／ 下書き ／ 記入済み（YYYY/MM/DD） ／ 作成済み（YYYY/MM/DD）

## 1. Rails アプリ
- アプリ名（英小文字とアンダースコア）：
- 画像のアップロード（Active Storage）を使うか：
- ほかは `docs/patterns.md` の I-1〜I-9 のとおり（ここに書き写さない）

## 2. Gemfile
`docs/patterns.md` の I-5 のとおり。足すものがあるときだけ、下の表に書く（無ければ「なし」）。

| gem | group | 何に使うか |

## 3. migration
`docs/schema.md` のとおり（ここに書き写さない）。作る順（外部キーの向き）だけを書く。

## 4. モデルの関連
| モデル | 関連 |

## 5. routes
`config/routes.rb` の全体。

## 6. 役割とログインの確認
役割ごとに：名前、モデル、名前空間（無ければ「なし」）、ログインを確かめる Controller、セッションに入れるもの。

## 7. レイアウト
- layout のファイル（役割ごとに分けるか、1つか）：
- ブレークポイント：
- ヘッダーの形（PC ／ SP）：
- サイドバー・ナビの形（PC ／ SP）：
- 本文の入れ物の幅・余白：
- トークン（色・余白・角丸・影・文字の大きさ）：

## 8. 共通 partial・CSS の部品
| ファイル | 何を出すか | 使う機能 | パターン |

## 9. locale
`config/locales/ja.yml` に入れるキー。

## 10. テストの土台
`spec/rails_helper.rb`・`spec/support/`・ファクトリ（全モデル分）。

## 11. worktree の DB
`docs/patterns.md` の I-3 のとおり。

## 12. 進める順番
（A-4 の表）
```

### A-4. 進める順番を決める

「7. 依存する機能」から、機械的に決める。

1. 依存が無い機能 → 第1グループ（並列）
2. 第1グループだけに依存する機能 → 第2グループ（第1グループの該当する機能が main に入ってから、並列）
3. 以下同じ。依存が輪になっていたら「？」

```markdown
| グループ | 機能（英語名） | 依存 | ブランチ・worktree | 始められる条件 |
|---|---|---|---|---|
| 1 | items | なし | `.claude/worktrees/items` | ベースが main に入っている |
| 2 | events | items | `.claude/worktrees/events` | items が main に入っている |
```

ベースで migration・routes・関連を全部作るので、「モデルがあること」だけの依存は、ベースで解ける。依存として残るのは、相手の機能の画面・コントローラー・モデルのメソッドを使うものだけ。解けた依存は、表の「依存」に「（ベースで解決）」と書く。

### A-5. 報告して止まる

次を返して終える。

- `docs/base.md` の「【案】」の一覧（何の話か・案・理由）
- 機能の間で食い違っていた所（どのテンプレのどの行か）
- 進める順番の表

## B. ベースを作る

### B-1. 入口の確認

`docs/base.md` に「【案】」・「？」・空欄があれば、その一覧だけを返して止まる。


### B-2. 作る（この順で。main の上で）

| 順 | 作るもの | 確かめること |
|---|---|---|
| 1 | Rails アプリ（無いとき）。パターン I-1。`compose.yaml`（I-2）を書き、`docker compose up -d` | `bin/rails -v`、`docker compose ps` |
| 2 | Gemfile（I-5 と 2 の表）。`bundle install`。`config/application.rb`（I-4）、`.rubocop.yml`（I-6） | `bin/rubocop` |
| 3 | `config/database.yml`（I-3） | `bin/rails db:prepare` |
| 4 | テストの土台（10、I-7） | `bundle exec rspec` が動く |
| 5 | migration（3）。全テーブル。`docs/patterns.md` の B-5 | `bin/rails db:migrate` → `db:rollback STEP=<数>` → `db:migrate` で往復できる |
| 6 | モデルのファイル（関連だけ。4）。バリデーション・scope・メソッドは書かない（各機能が書く）。ファクトリ（NULL 不可のカラムだけ） | |
| 7 | routes（5）。全機能分 | `bin/rails routes` が `docs/base.md` と同じ |
| 8 | ログインを確かめる Controller（6。役割ごと） | |
| 9 | レイアウト・トークン・ヘッダー・ナビ（7） | |
| 10 | 共通 partial・CSS の部品（8） | |
| 11 | locale（9） | |
| 12 | 本番と CI（I-8、I-9）。`.gitignore` に `.claude/worktrees/` を足す | `bin/ci` |

- S で作成済みのもの（順 1〜5、12）は飛ばす
- 書くのは `docs/base.md` にあるものだけ。足さない
- 途中でテンプレにも `docs/base.md` にもパターン集にもない判断が要ったら、書かずに止まって返す（AGENTS.md「止まるルール」）

### B-3. 確かめる

1. `bundle exec rspec`・`bin/rubocop` が通る
2. `bin/rails routes` が `docs/base.md` の 5 と同じ
3. レイアウトを 390px と 1440px で開いて見るための URL を挙げる（ヘッダー・ナビ・flash・空の本文）
4. ベースのファイルの一覧を `docs/base.md` の末尾に「## 13. ベースで作ったファイル」として書く（機能のブランチは、ここにあるファイルを触らない。触る必要が出たら止まる）
5. 各機能テンプレの「6. 触るファイル」に、ベースで作ったファイルのうち**その機能が中身を足すもの**（モデルのファイル・ファクトリ）が「変更」で入っているかを確かめる。入っていなければ、テンプレと行を挙げて返す（テンプレは人が直す）

### B-4. コミットと worktree

1. 人に、ベースをコミットしてよいかを聞く【止まる】。ハーネス（`.claude/`・`AGENTS.md`・`CLAUDE.md`・`docs/`）もコミットに入っていること（worktree は、コミットされたファイルしか持たない。入っていないと、worktree の中で Skill も Hook も動かない）
2. コミットされたら、第1グループの機能ごとに worktree を作る

```sh
git worktree add .claude/worktrees/<英語名> -b <英語名> main
cd .claude/worktrees/<英語名> && bundle install && bin/rails db:prepare
```

3. `docs/base.md` の状態を「作成済み」にする
4. 次を報告する
   - 作った worktree の一覧と、それぞれで始めるときの言い方：「`.claude/worktrees/<英語名>` で新しいセッションを開き、`/implement-feature <英語名>` と頼む」
   - 第2グループ以降の機能と、始められる条件
   - 390px・1440px で見る URL の一覧

## 機能が終わったあと（人が行う。頼まれたら手伝う）

1. 機能のブランチを main にマージする（`check-feature` が全部○になってから）
2. その機能に依存していた機能の worktree を、新しい main から作る
3. マージでぶつかったら、ベースのファイルを機能のブランチが触っている。直さずに、ぶつかったファイルを報告する
