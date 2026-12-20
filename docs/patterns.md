# パターン集（patterns.md）

実装は、ここにある書き方だけを使う。ここにないケースは、書かずに止まる（AGENTS.md「止まるルール」）。

- 各項目は「ケース → 書き方 → 理由 → 他の案と採らなかった理由」で書く
- 見出しの **【提案】** は、まだ人が確認していない初期案。【提案】のままでも、実装はその書き方を使う。人が実装を見て、残す項目は【提案】を外し、要らない項目は消す。直したいときは書き方を直してから外す。AI は【提案】を外さず、項目を消さない
- 機能テンプレの「パターン」の列と、実装の完了報告は、ID（例：`F-2`）で指す
- 「出典：本 x.y」は『コードレビューで学ぶ Ruby on Rails 第三版』の節。本と食い違うときは、本を優先して直す
- 10章（M）と 11章（C）は、どの機能にも当てはまる書き方。機能テンプレの「パターン」の列に書かれていなくても守る
- 例に出てくる名前（`Item`・`Order` など）は書き方の例。実際の名前は機能テンプレに従う

| 章 | ID |
|---|---|
| 1. 一覧・検索（scope） | L |
| 2. フォーム | F |
| 3. バリデーションとエラー表示 | V |
| 4. flash | FL |
| 5. UI 部品（SP 幅でも崩れない形） | U |
| 6. レイアウト | LY |
| 7. rspec | T |
| 8. 基本形（routes・controller・model・migration・権限） | B |
| 9. インフラ（開発環境・本番・CI） | I |
| 10. モデル・DB | M |
| 11. コード全般 | C |
| 付録：本との対応表 | — |

---

## 1. 一覧・検索（scope）

### L-1【提案】一覧を出す

- ケース：index でレコードを並べる
- 書き方：

```ruby
def index
  @items = Item.order(created_at: :desc, id: :desc)
end
```

- 理由：order が無いと並びは DB が決め、毎回変わりうる。同じ値の行があるとページ送りで行が重複・欠落するので、最後に `id` を足す
- 他の案：`default_scope` で並べる → 書いていない条件が全クエリに付き、集計や別の画面で気づかない事故になるので採らない

### L-2【提案】絞り込み・検索

- ケース：一覧を、画面から入れた条件で絞る
- 書き方：条件ごとにモデルの scope を作り、値が空なら絞らない。Controller は scope をつなぐだけ。フォームは GET

```ruby
# app/models/event.rb
scope :held_on, ->(date) { date.present? ? where(held_on: date) : all }

# controller
@events = Event.held_on(params[:held_on]).order(held_on: :asc, id: :asc)
```

```erb
<%= form_with url: events_path, method: :get do |form| %>
  <%= form.label :held_on, "開催日" %>
  <%= form.date_field :held_on, value: params[:held_on] %>
  <%= form.submit "絞り込む", name: nil %>
<% end %>
```

- 理由：条件に名前が付き、model spec で1つずつ確かめられる。GET なので URL を共有・再読み込みできる。scope は必ず Relation を返す（`all`）ので、つなげても壊れない
- 他の案：Controller に `if params[...]` を並べる → 条件が増えるたびに Controller が長くなり、model spec で確かめられない。ransack → gem が増え、params がそのまま検索条件になるので、許す条件を別に絞る必要がある

### L-3【提案】検索の入力が不正なとき

- ケース：日付の欄に日付でない文字、選択肢にない値などが URL で直接渡される
- 書き方：例外にせず「該当なし」として扱う。日付は scope の中で変換し、変換できなければ `none`

```ruby
scope :held_on, lambda { |value|
  next all if value.blank?

  date = ActiveModel::Type::Date.new.cast(value.to_s)
  date ? where(held_on: date) : none
}
```

- 理由：検索は URL を書き換えるだけで任意の値を送れる。500 エラーにしないことが入力の堅牢性。`ActiveModel::Type::Date` の `cast` は、日付にできない文字に nil を返す（例外を出さない）
- 他の案：`Date.parse` と `rescue` → 予想できる失敗を例外で処理することになる。Controller で確かめる → 条件ごとに Controller が長くなる

### L-4【提案】ページ送り

- ケース：件数が増える一覧
- 書き方：`ApplicationRecord` に scope を1つ置き、ページ番号が不正なら1ページ目にする

```ruby
# app/models/application_record.rb
PER_PAGE = 20
scope :page, ->(number) { limit(PER_PAGE).offset(PER_PAGE * ([number.to_i, 1].max - 1)) }

# controller
@orders = Order.order(created_at: :desc, id: :desc).page(params[:page])
```

- 理由：十数行で足り、`?page=abc`・`?page=-1` でも落ちない
- 他の案：kaminari・pagy → gem の追加になる。この規模では自分で書いたほうが全行を説明できる

### L-5【提案】一覧が空のとき

- ケース：0件の一覧
- 書き方：

```erb
<% if @orders.any? %>
  ...
<% else %>
  <p class="empty-note">注文はまだありません</p>
<% end %>
```

- 理由：見出しだけの画面は、壊れているのか0件なのかが分からない。else のある分岐は肯定形（ある）を先に書く
- 他の案：何も出さない → 上の理由で採らない。`if @orders.empty? … else` → 否定の条件は頭の中で反転して読むことになる
- 出典：本 5.12

### L-6【提案】一覧で関連を出す

- ケース：一覧の各行で、関連先の値を出す
- 書き方：`User.preload(:orders).order(created_at: :desc, id: :desc)`。has_many の関連は `preload` で読む。関連先の列で絞り込む・並べ替えるときだけ `eager_load` を使う
- 理由：行の数だけクエリが出る（N+1）のを防ぐ。has_many に `eager_load` を使うと、JOIN で親の行が子の数だけ増え、データが多いと遅くなる
- 他の案：has_many に `eager_load` → 上の理由で採らない。`includes` → `preload` と `eager_load` のどちらになるかが書き方から読めない
- 出典：本 1.7、1.13。関連に scope や `count` を重ねるときは M-9

---

## 2. フォーム

### F-1【提案】new と edit のフォーム

- ケース：レコードの作成・編集
- 書き方：`_form.html.erb` を1つ作り、new・edit から呼ぶ。`form_with model:` を使う

```erb
<%# app/views/items/_form.html.erb %>
<%= form_with model: item, class: "form-box" do |form| %>
  <div class="field">
    <%= form.label :name %>
    <%= form.text_field :name, required: true, maxlength: 50 %>
    <%= render "field_errors", record: item, attribute: :name %>
  </div>
  <%= form.submit class: "button" %>
<% end %>
```

- 理由：送り先（POST／PATCH）とボタンの文言を Rails が決める。入力に失敗しても値が残る
- 他の案：`form_with url:` で手書き → 値の復元とエラーの対応を自分で書くことになる。new と edit で別のフォーム → 項目を足すときに片方を忘れる

### F-2【提案】create・update の形

- ケース：フォームの保存
- 書き方：

```ruby
def create
  @item = Item.new(item_params)
  if @item.save
    redirect_to items_path, notice: "商品を登録しました"
  else
    render :new, status: :unprocessable_content
  end
end

private

def item_params
  params.expect(item: %i[name price])
end
```

- 理由：`save` の真偽で分岐すると、入力の間違いを例外にせず画面に戻せる。422 を返さないと Turbo がエラーの画面を描かない。`params.expect` は形の違うパラメータを 400 にする
- 他の案：`save!` と `rescue` → 予想できる失敗を例外で処理することになる。`params.require.permit` → 配列やハッシュが来たときに 500 になりうる

### F-3【提案】入力欄の種類

- ケース：入力欄を置く
- 書き方：値の種類に合うヘルパーを使い、モデルのバリデーションと同じ制限を HTML にも書く

| 値 | ヘルパー | 付ける属性 |
|---|---|---|
| 短い文字 | `text_field` | `required`、`maxlength` |
| メール | `email_field` | `required`、`autocomplete: "email"` |
| 電話番号 | `telephone_field` | `required`、`autocomplete: "tel"` |
| パスワード | `password_field` | `required`、`autocomplete: "new-password"`（ログインは `"current-password"`） |
| 整数 | `number_field` | `required`、`min`、`max`、`step: 1` |
| 日付 | `date_field` | `required`、`min`、`max` |
| 決まった選択肢 | `select`／`collection_select` | `include_blank` は必須でないときだけ |
| 長い文字 | `text_area` | `maxlength`、`rows` |

- 理由：SP で合うキーボードが出て、打ち間違いが減る。ただし HTML の制限は外せるので、守るのは必ずモデル（V-1）
- 他の案：すべて `text_field` → SP で数字や日付が打ちにくい。JS で検証 → サーバーと二重にルールを持つことになる

### F-4【提案】二重送信

- ケース：送信ボタンの連打
- 書き方：Turbo が送信中のボタンを無効にする（標準の動き）。文言を変えるときだけ `data: { turbo_submits_with: "送信中…" }`。重複してはいけないデータは DB の一意制約で守る（B-5）
- 理由：画面側は標準で足りる。通信が重なった場合の最後の守りは DB
- 他の案：Stimulus で無効化を書く → Turbo がもうやっていることの書き直しになる

### F-5【提案】削除・取り消せない操作

- ケース：削除、キャンセルなど、ボタン1つの操作
- 書き方：

```erb
<%= button_to "削除", item_path(item), method: :delete,
      class: "button button-danger", form: { data: { turbo_confirm: "「#{item.name}」を削除します。よろしいですか？" } } %>
```

- 理由：データを変える操作は GET にしない。`button_to` はフォームなので JS が無くても動く
- 他の案：`link_to` に `data-turbo-method` → 見た目がリンクで、JS が無いと GET になる

### F-6【提案】削除できないとき

- ケース：関連があって消せないレコードの削除
- 書き方：モデルの関連に `dependent: :restrict_with_error`。Controller は `destroy` の真偽で分岐

```ruby
def destroy
  item = Item.find(params.expect(:id))
  if item.destroy
    redirect_to items_path, notice: "商品を削除しました", status: :see_other
  else
    redirect_to items_path, alert: item.errors.full_messages.to_sentence, status: :see_other
  end
end
```

- 理由：消せない理由をモデルが持ち、画面に出せる。削除ボタンを隠すだけだと、URL を直接叩かれたときに守れない
- 他の案：ボタンを出さないだけ → サーバーで守っていない。`destroy!` と `rescue` → 予想できる失敗を例外で処理することになる
- 出典：本 1.12、2.4、5.5。消せない状態を画面で先に示す形は U-11、失敗がまず起きない削除は F-7

### F-7【提案】失敗がまず起きない削除

- ケース：関連の制限（F-6）が無いレコードの削除
- 書き方：`destroy!` を使い、`rescue` しない

```ruby
def destroy
  item = Item.find(params.expect(:id))
  item.destroy!
  redirect_to items_path, notice: "商品を削除しました", status: :see_other
end
```

- 理由：`destroy` は失敗しても false を返すだけで、戻り値を見ないと「削除しました」と出てしまう。`destroy!` なら例外になり、失敗に気づける。まれな失敗のために分岐を毎回書かずに済む
- 他の案：戻り値を見ない `destroy` → 上の理由で採らない。全部の削除で真偽の分岐を書く → 消せない条件があるもの（F-6）だけでよい
- 出典：本 3.13

---

## 3. バリデーションとエラー表示

### V-1【提案】バリデーションはモデルに書き、DB 制約と揃える

- ケース：入力のルール
- 書き方：

| ルール | モデル | DB |
|---|---|---|
| 必須 | `validates :name, presence: true` | `null: false` |
| 長さ | `validates :name, length: { maximum: 50 }` | なし |
| 一意 | `validates :email, uniqueness: true` | ユニークインデックス |
| 整数の範囲 | `validates :quantity, numericality: { only_integer: true, in: 1..3 }` | check 制約 |
| 関連 | `belongs_to :user`（必須が既定） | 外部キー、`null: false` |

- 理由：モデルは画面に理由を返すため、DB は画面以外（seed・コンソール・同時の書き込み）からも守るため
- 他の案：Controller で確かめる → 別の入口（seed・別の画面）で抜ける。モデルだけ → 同時に2件入る一意の違反を防げない

### V-2【提案】数値には必ず上限を付ける

- ケース：整数のカラムに入力を受ける
- 書き方：`numericality: { only_integer: true, in: 1..3 }` のように、必ず範囲を付ける（業務の上限が無いカラムは `less_than_or_equal_to: 2_147_483_647`）
- 理由：上限が無いと、integer の範囲を超える値で `ActiveModel::RangeError` になり、500 エラーになる
- 他の案：`greater_than: 0` だけ → 上の理由で採らない

### V-3【提案】enum は validate を付ける

- ケース：状態などの決まった値
- 書き方：`enum :status, { ordered: "ordered", canceled: "canceled" }, validate: true`
- 理由：`validate: true` が無いと、定義にない値を代入した時点で `ArgumentError` になり、500 エラーになる。文字列で持つと DB を見て意味が分かる
- 他の案：整数の enum → DB の値から意味が読めず、並びを変えると値がずれる

### V-4【提案】前後の空白・大文字小文字

- ケース：メールアドレス、名前、住所などの文字の入力
- 書き方：

```ruby
normalizes :email, with: ->(value) { value.strip.downcase }
normalizes :name, with: ->(value) { value.strip }
```

- 理由：空白だけの入力は `strip` のあと空になり、`presence` で弾ける。保存の前に整えるので、検索や一意の判定がぶれない
- 他の案：同じ整形を `before_validation` で書く → `normalizes` は検索（`find_by`）のときにも同じ変換が効く。別の属性から値を作る整形（タイトルから slug など）は `before_validation` でよい（M-6）

### V-5【提案】エラーは項目のすぐ下に出す

- ケース：フォームの入力エラー
- 書き方：共通 partial を1つ使う（ベースで作る）。ルートの要素は1つにし、エラーが無いときは何も出さない

```erb
<%# app/views/application/_field_errors.html.erb %>
<% messages = record.errors.full_messages_for(attribute) %>
<% if messages.any? %>
  <div class="field-errors">
    <% messages.each do |message| %>
      <p class="field-error"><%= message %></p>
    <% end %>
  </div>
<% end %>
```

- 理由：SP では画面が縦に長く、上にまとめると、どの項目のエラーかを探すことになる。ルートが複数あると、置く側の `gap` などの指定が partial の中の並びに効いてしまう
- 他の案：フォームの上にまとめて出す → 上の理由で採らない。`field_error_proc` でエラーの文を差し込む → 全フォームの HTML が暗黙に変わり、ERB を読んでも分からない
- 出典：本 2.3

### V-6【提案】メッセージと項目名は ja.yml

- ケース：エラーメッセージ、項目のラベル
- 書き方：項目名は `config/locales/ja.yml` の `activerecord.attributes.<モデル>.<項目>`。メッセージは Rails の既定の日本語（`rails-i18n`）を使い、変えるものだけ `activerecord.errors.models.<モデル>.attributes.<項目>.<種類>` に書く。機能テンプレの「エラーメッセージ」が「既定」なら何も足さない
- 理由：ラベルとエラーの項目名が1か所で揃う
- 他の案：`validates ..., message: "..."` をモデルに直接書く → 項目名とメッセージが別の場所に分かれる

### V-7【提案】存在しない ID・形の違うパラメータ

- ケース：URL の ID を書き換えられる、想定しない形のパラメータが来る
- 書き方：`find` を使い、`rescue` や nil の分岐を足さない（見つからなければ 404）。どこを起点に `find` するかは B-4。パラメータは `params.expect`（形が違えば 400）
- 理由：Rails の標準の動きで、存在しないものは 404、壊れたリクエストは 400 になる
- 他の案：`find_by` と `if nil` → 全アクションに分岐が増える。`rescue_from` で一覧に戻す → 存在しないことを隠し、誤った URL に気づけない

---

## 4. flash

### FL-1【提案】成功は notice を付けて redirect

- ケース：作成・更新・削除が成功した
- 書き方：`redirect_to items_path, notice: "商品を登録しました"`（destroy は `status: :see_other` を付ける。F-7）
- 理由：redirect すると、再読み込みで二重に送信されない
- 他の案：`render` で完了画面を出す → 再読み込みで再送信される

### FL-2【提案】フォームの失敗では flash を使わない

- ケース：バリデーションに落ちた
- 書き方：`render :new, status: :unprocessable_content` だけ。メッセージは項目の下（V-5）
- 理由：`flash` は次のリクエストまで残るので、`render` と組み合わせると次の画面にも出る
- 他の案：`flash.now[:alert]` で「入力に誤りがあります」→ 項目の下のエラーと二重になる。項目に結び付かない失敗（外部 API のタイムアウトなど）で `render` するときは `flash.now[:alert]` を使う（M-13）

### FL-3【提案】フォーム以外の拒否は alert を付けて redirect

- ケース：削除できない、もう締め切っている、など、ボタン1つの操作が拒否された
- 書き方：`redirect_to items_path, alert: item.errors.full_messages.to_sentence, status: :see_other`
- 理由：戻る画面にフォームが無いので、項目の下には出せない
- 他の案：専用のエラー画面 → 画面が増える

### FL-4【提案】flash の表示は layout の1か所

- ケース：flash を画面に出す
- 書き方：layout で `<%= render "flash" %>`。キーは `notice` と `alert` の2つだけ。ルートの要素は1つにする

```erb
<%# app/views/application/_flash.html.erb %>
<div class="flash-area">
  <% if notice %><p class="flash flash-notice" role="status"><%= notice %></p><% end %>
  <% if alert %><p class="flash flash-alert" role="alert"><%= alert %></p><% end %>
</div>
```

- 理由：どの画面でも同じ場所・同じ見た目で出る。`role` で読み上げソフトにも伝わる。クラス名はフルで書くので検索できる
- 他の案：`flash.each` でキーからクラス名を組み立てる → クラス名を検索できなくなる。キーを増やす（success・warning）→ 使い分けの判断が増える
- 出典：本 2.3、2.6

---

## 5. UI 部品（SP 幅でも崩れない形）

### U-1【提案】CSS の置き方

- ケース：見た目を書く
- 書き方：素の CSS。色・余白・角丸・影は `app/assets/stylesheets/tokens.css` の CSS 変数だけを使う。部品ごとに1ファイル（`components/item_card.css`）。クラス名は意味で付ける（`item-card`）。ERB に `style="…"` を書かない
- 理由：値が1か所にまとまり、画面ごとのぶれが出ない
- 他の案：Tailwind・Bootstrap → ビルドやクラスの規約が増える。インラインの style → 値が散らばる

### U-2【提案】ボタン・リンク

- ケース：押すもの
- 書き方：ページ移動は `link_to`、データの変更は `button_to`。高さは 44px 以上（`min-height`）。SP では幅 100%、768px 以上で内容の幅

```css
.button { display: inline-flex; align-items: center; justify-content: center; min-height: 44px; width: 100%; padding: 0 var(--space-4); }
@media (width >= 768px) { .button { width: auto; } }
```

- 理由：指で押せる大きさを確保する。SP で横に並べると文言が折り返して崩れる
- 他の案：SP でも横並び → 文言の長さで崩れる

### U-3【提案】カードの一覧

- ケース：レコードをカードで並べる（列の少ない一覧）
- 書き方：SP は1列、768px 以上は列を増やす。カード全体をリンクにする

```css
.item-list { display: grid; gap: var(--space-4); grid-template-columns: 1fr; }
@media (width >= 768px) { .item-list { grid-template-columns: repeat(auto-fill, minmax(280px, 1fr)); } }
```

- 理由：列の数を幅に任せられ、幅ごとの指定が要らない。カード全体がリンクだと SP で押しやすい
- 他の案：`float`・`flex-wrap` と幅の計算 → 余白の計算が要り、端で崩れやすい

### U-4【提案】表

- ケース：列の多い一覧を出す
- 書き方：`<table>` を、横スクロールする入れ物に入れる。画面全体は横スクロールさせない

```erb
<div class="table-scroll"><table class="data-table">…</table></div>
```

```css
.table-scroll { overflow-x: auto; }
.data-table { width: 100%; min-width: 640px; border-collapse: collapse; }
.data-table th, .data-table td { white-space: nowrap; }
```

- 理由：表の形のまま SP でも読め、はみ出すのは表の中だけになる
- 他の案：SP だけカードに組み替える → 同じ内容の HTML か CSS を2通り持つことになる

### U-5【提案】長い文字・画像

- ケース：人が入力した文字（名前・住所・URL）、画像を出す
- 書き方：

```css
.site-main { overflow-wrap: anywhere; }
img { max-width: 100%; height: auto; }
```

- 理由：切れ目のない長い文字（英数字の連続）と大きい画像は、入れ物からはみ出して横スクロールを出す
- 他の案：`text-overflow: ellipsis` で切る → 内容が読めなくなる。必要な所だけ、機能テンプレに書いて使う

### U-6【提案】入力欄

- ケース：フォームの入力欄
- 書き方：ラベルは欄の上、欄は幅 100%、文字は 16px 以上

```css
.field { display: grid; gap: var(--space-1); }
.field input, .field select, .field textarea { width: 100%; min-height: 44px; font-size: 16px; }
```

- 理由：16px より小さいと、iOS が入力のときに画面を拡大する。ラベルを横に置くと SP で欄が狭くなる
- 他の案：ラベルと欄を横並び → 上の理由で採らない。placeholder をラベル代わり → 入力すると何の欄か分からなくなる

### U-7【提案】状態のバッジ

- ケース：状態（注文済み・キャンセル済みなど）を色付きで出す
- 書き方：クラス名はフルで書いて条件で選ぶ。表示の文言はヘルパーで `case` を使って返す（U-9）

```erb
<span class="<%= class_names("status-badge", "status-badge-ordered": order.ordered?, "status-badge-canceled": order.canceled?) %>">
  <%= order_status_text(order) %>
</span>
```

```ruby
# app/helpers/orders_helper.rb
def order_status_text(order)
  case order.status
  when "ordered" then "注文済み"
  when "canceled" then "キャンセル済み"
  else raise ArgumentError, "unknown status: #{order.status}"
  end
end
```

- 理由：クラス名も文言もフルで書くので、使っている場所を検索できる。定義にない状態が来たら、黙って空を出さずに気づける
- 他の案：`"status-badge-#{order.status}"`、`human_attribute_name("status.#{order.status}")` → 名前を組み立てると検索できず、不要になったものを消せない
- 出典：本 2.1、2.6

### U-8【提案】画像のアップロードと表示

- ケース：レコードに画像を1枚付ける（Active Storage。`docs/base.md` で「画像を使う」としたときだけ）
- 書き方：モデルに添付と大きさ（variant）を定義し、種類とサイズを自分のバリデーションで確かめる。表示は必ず variant を使う

```ruby
# app/models/item.rb
IMAGE_CONTENT_TYPES = %w[image/jpeg image/png image/webp].freeze
IMAGE_MAX_BYTES = 15.megabytes

has_one_attached :image do |attachable|
  attachable.variant :thumb, resize_to_fill: [192, 144]
  attachable.variant :large, resize_to_fill: [800, 600]
end

validate :image_must_be_allowed_content_type
validate :image_must_be_within_max_bytes

private

def image_must_be_allowed_content_type
  return unless image.attached?

  errors.add(:image, :content_type) unless IMAGE_CONTENT_TYPES.include?(image.content_type)
end

def image_must_be_within_max_bytes
  return unless image.attached?

  errors.add(:image, :too_large) if image.byte_size > IMAGE_MAX_BYTES
end
```

```erb
<%# フォーム %>
<%= form.label :image %>
<%= form.file_field :image, accept: Item::IMAGE_CONTENT_TYPES.join(",") %>
<%= render "field_errors", record: item, attribute: :image %>

<%# 表示。画像が無いときに出すものは、機能テンプレに従う %>
<% if item.image.attached? %>
  <%= image_tag item.image.variant(:large), alt: "#{item.name}の画像", class: "item-image" %>
<% end %>
```

```css
.item-image { width: 100%; height: auto; aspect-ratio: 4 / 3; object-fit: cover; }
```

  `params.expect` に `:image` を足す。エラーの文は `ja.yml` の `activerecord.errors.models.<モデル>.attributes.image.content_type`・`too_large`。variant の大きさ・上限のサイズ・許す種類は、機能テンプレの値を使う
- 理由：`content_type` は Active Storage がファイルの中身の先頭を見て決めるので、名前だけ `.jpg` にした別の種類のファイルを弾ける。`accept` は選ぶ画面を絞るだけで、外せる。元の画像をそのまま出すと、大きい写真で SP の通信が重くなり、縦横比がばらばらで並びが崩れる。`aspect-ratio` を書くと、読み込みの前後で高さが変わらない
- 他の案：`active_storage_validations` などの gem → 十数行で書ける。CarrierWave・Shrine → Rails 標準の Active Storage で足りる。S3 に置く → Render のディスクで足り、外部のサービスと鍵が増えない
- 出典：本 5.10（何を確かめるかが名前で分かるようにする）、5.11
- テスト（T-3 の「自分で実装した検証」）：画像でないファイル、拡張子だけ画像のファイル、上限を超えるサイズ。ファイルは `spec/fixtures/files/` に置き、`file_fixture("sample.jpg")` で使う

### U-9【提案】ビューにロジックを書かない

- ケース：表示のための分岐・組み立て（状態の文言、選択肢の一覧など）
- 書き方：ERB には結果の表示だけを書く。表示のための処理はヘルパーに移し、helper spec で確かめる。画面に関係なく要る計算（合計など）はモデルのメソッドにする。ヘルパーのメソッド名は、何の表示かが分かる接頭辞を付ける（`order_status_text`）。作るヘルパーは機能テンプレに書かれたものだけ
- 理由：ERB の中の処理は構造を読みにくくし、確かめるのに画面を動かすテストが要る。ヘルパーとモデルは単体で速く確かめられる。ヘルパーはどこからでも呼べるので、名前がぶつからないようにする
- 他の案：ERB に `if/elsif` や `map` を書く → 上の理由で採らない。モデルに文言・HTML・URL を返すメソッドを書く → 表示の都合がモデルに入る。Decorator・ViewComponent → 新しい概念と gem が増える（設計思想）
- 出典：本 2.1、5.10

### U-10【提案】partial のルート要素は1つ、マージンを付けない

- ケース：partial を作る
- 書き方：ルートの要素を1つにする。ルートの要素に margin を付けず、余白は置く側（親の `gap` や、包む要素）で付ける
- 理由：ルートが複数あると、置く側の `display: flex; gap` などが partial の中の並びに効いてしまう。partial が余白を持つと、別の場所で使うときに打ち消しの指定が要る
- 他の案：partial のルートに `margin` を書く → 上の理由で採らない
- 出典：本 2.3、2.8

### U-11【提案】一時的に使えない機能は、隠さず非活性にする

- ケース：今は使えない操作（締め切りを過ぎた、まだデータが無い、関連があって消せない）のボタン
- 書き方：ボタンを消さずに `disabled: true` で出し、近くに理由を書く。権限が無くて使えないものは、出さない。どちらの場合も、サーバーでも必ず拒否する（F-6、FL-3、B-4）

```erb
<%= button_to "キャンセル", order_cancellation_path(order), disabled: !order.cancelable?, class: "button" %>
<% unless order.cancelable? %><p class="page-note">締め切りを過ぎたため、キャンセルできません</p><% end %>
```

- 理由：消えると、機能が無いのか今だけ使えないのかが分からず、不具合に見える。要素が消えると、ほかの要素の位置も変わる。画面の制御は URL を直接叩けば外せる
- 他の案：条件でボタンを消す → 上の理由で採らない。押させてからエラーを出すだけ → 理由を先に伝えられない
- 出典：本 2.4

### U-12【提案】I18n のキーは絶対キーで書く

- ケース：ビューの文言を `ja.yml` に置くとき
- 書き方：`t("views.items.index.title")` のように、フルのキーで書く
- 理由：`t(".title")` の相対キーは、ファイルを動かすと参照先が変わり、キー名が画面に出る。フルのキーは、検索すると使っている場所が見つかる
- 他の案：`t(".title")` → 上の理由で採らない
- 出典：本 2.5

### U-13【提案】「詳細」リンクを作らない

- ケース：一覧から詳細の画面へ進むリンク
- 書き方：タイトルなど対象を表す文字、画像、またはカード全体（U-3）をリンクにする。表（U-4）では名前の列をリンクにする
- 理由：「詳細」だけの短いリンクは押しにくく（特に SP）、置くためだけの要素が増える
- 他の案：`link_to "詳細", item_path(item)` → 上の理由で採らない
- 出典：本 2.7

### U-14【提案】HTML タグは意味で選ぶ

- ケース：すべての画面
- 書き方：見出しは `h1` から順に使い、レベルを飛ばさない・逆転させない。文字の大きさや余白のためにタグを選ばず、CSS のクラスで調整する。ナビは `nav`、段落は `p`
- 理由：読み上げソフトと検索エンジンは、タグからページの構造を読む
- 他の案：文字を大きくするために `h4` を使う → 上の理由で採らない
- 出典：本 2.9

### U-15【提案】Stimulus は配下の DOM だけを触る

- ケース：JS が必要になったとき（機能テンプレに Stimulus Controller が書かれているときだけ）
- 書き方：`app/javascript/controllers/` の Stimulus Controller に書く。要素は target で取り、無理なら `this.element` を起点にする。外から要る値は value で HTML から渡す。リクエストを送らず JS だけ動かすボタンは `button_tag`
- 理由：`document` から取ると、スコープの外まで操作し、同じ Controller が複数あると二重に動く。特定のページの構造に頼ることになる
- 他の案：`document.querySelector`、`<script>` の直書き、`onclick` → 上の理由で採らない
- 出典：本 2.10、2.11

### U-16【提案】Turbo に使う ID には turbo_ を付ける

- ケース：Turbo Frame・Turbo Stream を使うとき
- 書き方：`turbo_frame_tag "turbo_new_task"`、`dom_id(@item, :turbo_item)` のように、`turbo_` で始まる具体的な名前にする
- 理由：ID は見た目・アンカー・ラベル・JS にも使われる。Turbo 用は動きに関わるので、検索して見分けられるようにする
- 他の案：`"items"` のような短い ID → 検索で大量に当たり、変え漏れが起きる
- 出典：本 2.13

### U-17【提案】デザイントークン

- ケース：色・余白・角丸・文字の値を決める
- 書き方：値は `app/assets/stylesheets/tokens.css` の `:root` だけに書く。部品の CSS は変数だけを使い、`#fff` や `12px` を直接書かない。余白は 4px 刻み。色の値は `docs/base.md` の指定（仕様書のデザイン）に合わせ、変数の名前はここのものを使う

```css
:root {
  /* 色 */
  --color-accent: #1864ab;
  --color-on-accent: #fff;
  --color-text: #222;
  --color-muted: #6b6b6b;
  --color-border: #e5e5e5;
  --color-bg: #fff;
  --color-bg-sub: #f6f5f3;
  --color-danger: #c92a2a;
  --color-danger-bg: #fff5f5;
  --color-success: #237032;
  --color-success-bg: #ebfbee;

  /* 余白（4px 刻み） */
  --space-1: 4px;
  --space-2: 8px;
  --space-3: 12px;
  --space-4: 16px;
  --space-6: 24px;
  --space-8: 32px;

  /* 角丸 */
  --radius: 8px;
  --radius-small: 4px;

  /* 文字 */
  --font: -apple-system, blinkmacsystemfont, "Hiragino Sans", "Noto Sans JP", sans-serif;
}
```

- 理由：値が1か所にあると、画面ごとに余白や色がぶれない。刻みが決まっていると、要素の間隔がそろう
- 他の案：部品ごとに値を書く → 似ているが違う値が増える。Sass の変数 → ビルドが要る
- 出典：前のプロジェクトの `tokens.css`（本には記述なし）

---

## 6. レイアウト

### LY-1【提案】モバイルファーストとブレークポイント

- ケース：全画面
- 書き方：`<meta name="viewport" content="width=device-width,initial-scale=1">`。CSS は SP の形を先に書き、広い画面の分だけ `@media (width >= 768px)` で足す。ブレークポイントは 768px の1つだけ
- 理由：SP の形が基本になり、上書きが一方向になる。ブレークポイントが1つなら、確かめる幅も2つで済む（390px と 1440px）
- 他の案：PC を先に書いて `max-width` で削る → 打ち消しの指定が増える。ブレークポイントを複数 → 確かめる幅が増える

### LY-2【提案】本文の入れ物

- ケース：全画面の本文
- 書き方：

```css
.site-main { width: 100%; max-width: 960px; margin-inline: auto; padding: var(--space-4); }
```

- 理由：SP では左右に余白ができ、PC では行が長くなりすぎない
- 他の案：画面ごとに幅を決める → 画面ごとにぶれる

### LY-3【提案】ヘッダー・ナビゲーション

- ケース：ヘッダーとナビゲーション
- 書き方：形は `docs/base.md`（ベース作り）で人が決めたものを使う。初期案は次のとおり
  - 項目が少ないナビ（4つまで）：ヘッダーにロゴとナビ。SP ではナビを等分のタブにし、文言を折り返さない
  - 項目が多いナビ（5つ以上）：768px 以上は左にサイドバー、SP では上に横スクロールするナビ（`overflow-x: auto; white-space: nowrap`）
- 理由：JS（開閉するメニュー）を使わずに、項目が増えても崩れない
- 他の案：ハンバーガーメニュー → 開閉の JS と状態が増える

### LY-4【提案】画面に横スクロールを出さない

- ケース：全画面
- 書き方：はみ出す部品は、部品の側で `overflow-x: auto`（U-4）か折り返し（U-5）にする。`body` に `overflow-x: hidden` を付けて隠さない
- 理由：隠すと、はみ出した内容に届かなくなり、崩れにも気づけない
- 他の案：`body { overflow-x: hidden }` → 上の理由で採らない

### LY-5【提案】ページのタイトル・見出し

- ケース：全画面
- 書き方：各画面の先頭で `<% content_for :title, "商品一覧" %>`、layout の `<title>` で出す。画面の見出しは `<h1>` を1つ
- 理由：タブと履歴で画面を見分けられる。見出しの階層が読み上げソフトに伝わる
- 他の案：全画面で同じタイトル → 見分けられない

### LY-6【提案】layout は役割ごとに分ける

- ケース：役割（例：一般のユーザーと管理者）で、ヘッダーやナビが違う
- 書き方：役割ごとに layout のファイルを作り、その名前空間の基底 Controller で `layout "admin"` と指定する（B-4、B-8）。layout の中で役割の分岐をしない
- 理由：分岐を間違えると、一般のユーザーに管理用のメニューが見える。分岐が増えると layout が読みにくくなる
- 他の案：1つの layout の中で `if admin?` と出し分ける → 上の理由で採らない
- 出典：本 2.2

---

## 7. rspec

### T-1【提案】テストの種類

- ケース：どこで何を確かめるか
- 書き方：
  - system spec は必ず書く。基本の操作と、操作後の画面の変化（表示・移動先）だけを確かめる。細かい条件を網羅しない
  - 細かいルール・境界は model spec で確かめる
  - ヘルパーを作ったら helper spec を書く（U-9）
  - view spec・request spec は、機能テンプレに行があるときだけ書く（view に複雑な分岐があるとき、画面から送れない異常なリクエストを確かめるとき）
  - 書くケースは機能テンプレの「5. rspec」の行だけ（足さない・減らさない）
- 理由：system spec は書くのも動かすのも時間がかかり、関係のない仕様変更でも直すことになる。model spec と helper spec は速く、値を1つずつ確かめられる
- 他の案：全部の種類を書く → 書くのも直すのもコストが大きい。system spec で細かいバリデーションを網羅する → 遅く、落ちた原因を追いにくい
- 出典：本 4.4、4.19、2.1

### T-2【提案】example の書き方

- ケース：すべての example
- 書き方：準備・実行・検証の順に書く。入力値と期待値はベタ書きにし、期待値をテスト対象のメソッドで計算しない。データはローカル変数で作るのを標準にする。複数の example で同じ準備をするときだけ `before` にまとめる（`before` には準備だけを書き、`visit`・クリックなどの実行は `it` に書く）。`let`・`let!` は、機能テンプレに指定があるときだけ使う

```ruby
describe "#total_for" do
  it "単価600円を2個で、税込み1296円を返すこと" do
    order = build(:order, unit_price: 600)

    expect(order.total_for(2)).to eq 1296
  end
end
```

- 理由：1つの example を読むだけで、何を入れると何が起きるかが分かる。期待値を対象のコードで計算すると、同じ間違いをしていても通る。使わない `let` と広いスコープは読みにくい
- 他の案：`let`・`let!` を既定にする → 定義が離れ、どの値がその example に関わるかが見えない。`let!` は「使わざるを得ない事情がある」と読み手に考えさせる。DRY のために共通化する → テストは DRY より読みやすさを優先する
- 出典：本 4.3、4.6、4.7、4.15

### T-3【提案】異常値のケース

- ケース：入力を受ける項目のテスト
- 書き方：テストするのは、自分で実装した部分。Rails 標準の機能そのものの動作確認は、既定では書かない。機能テンプレにある行を、そのまま example にする

| 区分 | 例 | 書くか |
|---|---|---|
| 自分で実装した検証 | `validate :〜` のカスタムバリデーション（U-8 の画像の種類・サイズなど） | 書く |
| 自分で実装した scope・メソッド | 検索の scope に不正な値（L-3）、ページ番号に不正な値（L-4）、業務ルールの境界（個数の上限、締め切りの時刻） | 書く。境界は「ちょうど」と「1つ外」の両方 |
| 自分で書いた取得の仕方 | 他人のレコードの ID（`current_user.orders.find`。B-4） | 書く（T-5） |
| Rails 標準のバリデーションだけで実現する項目 | `presence`、`length`、`numericality`、`uniqueness`、enum の `validate: true`、存在しない ID の 404 | 既定では書かない。業務上とくに重要で、人がテストすると決めたものだけ、機能テンプレに行を書く |

- 理由：標準の機能は Rails の側でテストされている。同じ確認を並べると、固有のロジックのテストが埋もれ、書き忘れる。重要な項目は、重複しても書く価値がある
- 他の案：全項目に必須・長さ・範囲のテストを書く → 上の理由で採らない。正常系だけ → 自分で書いた境界の間違い（`<` と `<=`）に気づけない
- 出典：本 4.8

### T-4【提案】system spec

- ケース：画面の操作のテスト
- 書き方：
  - SP 幅（390px）で動かす（PC 幅だけで使う画面が `docs/base.md` にあれば、その画面は 1440px）
  - 押した次の行で、新しい画面の文言などを `expect(page).to have_...` で待つ。`sleep` を使わない
  - 結果は、レコードではなく画面で確かめる（表示と、必要なら `have_current_path` で移動先）
  - 要素は文言・ラベルで探す。それで特定できない要素は `data-test-id` を付けて探す。CSS のクラスで探さない

```ruby
it "商品を登録すると、一覧に名前が出ること" do
  visit new_item_path
  fill_in "名前", with: "サンプル商品"
  fill_in "価格", with: "600"
  click_button "登録する"

  expect(page).to have_content("商品を登録しました")
  expect(page).to have_content("サンプル商品")
end
```

```erb
<%= link_to item_path(item), data: { test_id: dom_id(item) } do %>…<% end %>
```

```ruby
find("[data-test-id='#{dom_id(item)}']").click
```

- 理由：待たずに次の操作をすると、前の画面の要素を押してときどき落ちる。レコードだけを見ると、移動先や表示の間違いに気づけない。デザインは変わりやすく、クラスで探すと見た目の直しで落ちる
- 他の案：`sleep` → 何を待っているかが分からず、短いと落ち、長いと遅い。テストのためだけの CSS クラスを付ける → 見た目のクラスと区別がつかない
- 出典：本 4.4、4.5、4.17

### T-5【提案】権限のケース

- ケース：ログインが要る画面、本人のものだけ見られる画面
- 書き方：system spec で「ログインしていない場合」と「他人のものを指定した場合」を書く（機能テンプレの「権限」の行）
- 理由：権限の漏れは、普通に使っていても気づけない
- 他の案：model spec だけ → Controller の取り方（B-4）を確かめられない

### T-6【提案】日時

- ケース：締め切り、期間など、日時で結果が変わるルール
- 書き方：モデルに `Time.current` を直接書かず、日時を外から渡す。scope は引数で受け、バリデーションはカラムの値と比べる。model spec では固定の日時を渡し、`travel_to` を使わない。system spec で現在時刻を固定する必要があるときだけ `travel_to` を使う

```ruby
scope :published, ->(at = Time.current) { where(published_at: ..at) }

# model spec
expect(Article.published(Time.zone.local(2026, 12, 22, 10, 0, 0))).to include(article)
```

- 理由：モデルが現在時刻に依存すると、model spec のあちこちで `travel_to` が要り、なぜ要るのかがテストから読めない。境界の時刻をそのまま渡して確かめられる
- 他の案：モデルの中で `Time.current` を使い、テストで `travel_to` → 上の理由で採らない。テストで `Time.current.tomorrow` のような相対の値を使う → 動かした時刻で結果が変わる
- 出典：本 1.11

### T-7【提案】FactoryBot

- ケース：テストのデータ
- 書き方：
  - ファクトリに書くのは「バリデーションで必須で、デフォルト値を持たない属性」だけ。`create(:item)` だけでバリデーションが通るようにする
  - モデル・DB にデフォルト値があるカラムは書かない
  - 状態と、一緒に必須になる属性の組は trait にする（`create(:order, :canceled)`）
  - 必須でない関連はファクトリ本体で作らず、`with_〜` の trait で作る
  - そのテストの結果に関わる値は example の中で指定する。関わらない値は指定しない
  - 値は役割が分かる名前にする（`"公開済みの商品"`。`"商品1"`・`"商品2"` のような連番にしない）
- 理由：ファクトリの値にテストが暗黙に頼ると、読んでも前提が分からない。余計な値があると、検証に使う値だと読み手が思い、落ちるべきテストが別の理由で通ることがある
- 他の案：「よく使うから」とファクトリに属性を足す → 打ち消す手間と、原因の追いにくい失敗を生む。fixtures → 全テストが同じデータを共有する
- 出典：本 4.3、4.9、4.10、4.11、4.16、4.18

### T-8【提案】describe・context・it

- ケース：spec の組み立て
- 書き方：`describe` はテストの対象（model spec はクラス名と `#メソッド`／`.クラスメソッド`、system spec は機能の名前）。`context` は条件（「〜の場合」）で、条件を作るコードをすぐ下に書く。`it` は期待する結果を具体的に書く（「〜こと」）。結果に条件が複数あるなら全部書き、条件ごとに確かめられるデータを用意する。「正しいこと」「正常に処理される」と書かない
- 理由：何が正しいのかが書かれていないテストは、落ちたときに実装の間違いか仕様の違いかを判断できない。説明が曖昧だと、仕様の一部を満たさなくても通る
- 他の案：`it "戻り値が正しいこと"` → 上の理由で採らない
- 出典：本 4.1、4.2、4.13、5.10

### T-9【提案】「されないこと」だけを確かめない

- ケース：表示されない・含まれない・作られないことのテスト（絞り込み、権限、非公開など）
- 書き方：「される」条件のデータも一緒に用意し、両方を確かめる（出るものが出て、出ないものが出ない）。書いたあと、条件を一時的に逆にして落ちることを確かめる
- 理由：「されない」だけのテストは、データが作られていない・URL の間違い・文言の打ち間違いでも通る
- 他の案：`expect(page).not_to have_content(...)` だけ → 上の理由で採らない
- 出典：本 4.12

### T-10【提案】許可していないパラメータの漏れに気づく

- ケース：フォームに項目を足した
- 書き方：保存した値を、画面で確かめる system spec を書く（登録のあとに一覧・詳細・編集の画面で、入力した値が出ることを確かめる）
- 理由：`params.expect` の許可リストに足し忘れた項目は、エラーにならずに捨てられる。必須でない項目は気づかれないまま残る
- 出典：本 4.14。本は `config.action_controller.action_on_unpermitted_parameters = :raise` を test・development に設定する方法を挙げている。この設定が `params.expect`（F-2）に効くかは未確認（前のプロジェクトの記録では、Rails 8.1 で効かなかった）。効くなら I-4 に足す

---

## 8. 基本形（routes・controller・model・migration・権限）

### B-1【提案】routes

- ケース：ルートを足す
- 書き方：`resources`／`resource` と `only:` だけで書く。ログイン中の人に1つしかないものは単数の `resource`。ネストしたら `module:` を付ける

```ruby
resources :items, only: %i[index show]
resource :profile, only: :show
resources :orders, only: %i[index show] do
  resource :cancellation, only: :create, module: :orders
end
namespace :admin do # 役割ごとの名前空間（docs/base.md の「役割」にあるものだけ）
  resources :items
end
```

- 理由：URL と Controller の場所を予測できる。`only:` で、作っていないアクションのルートができない
- 他の案：`get "…", to: "…"` の単発ルート、`member do … end` → 7アクションの外に出る入口になる

### B-2【提案】7アクションに収まらない操作

- ケース：キャンセル、公開、入金確認、並び替えなど
- 書き方：機能テンプレに書かれたコントローラーの `create`／`update`／`destroy` にする（例：キャンセル → `Orders::CancellationsController#create`）。対応するモデルが無くてもリソースにしてよい。テンプレに無ければ止まる
- 理由：操作を「何を作る・変える・消すか」で表すと、7アクションのままでいられ、URL から操作の意図が読める
- 他の案：`OrdersController#cancel` → Controller ごとに独自のアクションが増える。既存の `update` に混ぜる → B-11
- 出典：本 3.1、3.8、3.12

### B-3【提案】Controller の形

- ケース：すべての Controller
- 書き方：
  - Controller に書くのは、取得・モデルのメソッドの呼び出し・画面の切り替え。7アクション以外のメソッドは `private` の下に置く
  - 計算・条件の判定・複数レコードの組み立てと更新は、モデルのメソッドにする
  - メール送信などの外部への副作用は、モデルの保存の処理に埋め込まず、Controller で呼ぶ（M-13）
  - 表示のための処理（文言・HTML・URL を返す）はモデルに置かず、ヘルパーに置く（U-9）
- 理由：Controller が関連の組み立て方を知らなければ、構造を変えたときの影響が小さい。モデルのメソッドは model spec で確かめられる
- 他の案：Service クラスに切り出す → 設計思想で採らない（置き場所の選択肢が増える）。モデルが本来の責務でない知識を持ち始めたときは M-10
- 出典：本 3.2、3.10、2.1

### B-4【提案】権限

- ケース：ログイン、本人のもの、役割ごとの画面
- 書き方：
  - `ApplicationController` で全画面をログイン必須にし、開ける画面だけ機能テンプレの指定どおりに `only:` で外す（`except:` は使わない）
  - レコードはログイン中の人を起点に取る：`current_user.orders.find(params.expect(:id))`（他人のものは 404）。作るときも `current_user.orders.build(...)`
  - テーブル全体から `Item.find(params.expect(:id))` で取ってよいのは、誰のものでもないレコードと、全体を扱う役割（管理者など）の画面だけ
  - 役割が複数あるとき（例：一般のユーザーと管理者）は、役割ごとに名前空間を分け（例：`Admin::`）、その名前空間の `ApplicationController` でその役割のログインを確かめる。役割と名前空間の名前は `docs/base.md` の「役割」に従う
  - CI の Brakeman で、起点の無い find を検出する（I-9）
- 理由：付け忘れても「見られない」側に倒れる。URL やフォームの値は書き換えられるので、取るときに持ち主で絞る。1つの Controller の中で役割の分岐をすると、書き間違いが権限の漏れになる
- 他の案：`Order.find` のあとに持ち主を確かめる → 書き忘れると他人のものが見える。共用の Controller で `if admin?` と分岐する → 上の理由で採らない
- Pundit などの権限チェックの gem：既定では入れない。本（3.9）は導入を勧め、入れない場合は Brakeman で確かめるとしている。ここでは後者を採る。本人起点の取得と名前空間で表せない権限（同じ役割の中で、できることが人や状態で変わるなど）が出たら、止まって人に確認する。入れるかどうかは人が決め、`docs/base.md` に書く
- 出典：本 3.9、3.11、3.12、5.14

### B-5【提案】migration

- ケース：テーブル・カラムを足す
- 書き方：

```ruby
create_table :orders do |t|
  t.references :user, null: false, foreign_key: true
  t.integer :quantity, null: false
  t.string :status, null: false, default: "ordered"
  t.timestamps
end
add_index :orders, %i[user_id held_on], unique: true
add_check_constraint :orders, "quantity BETWEEN 1 AND 3", name: "orders_quantity_range"
```

  ほかのテーブルを参照するカラムには、必ず外部キー制約を付ける（`foreign_key: true`）。仕様書の型が「参照」とだけあり、制約欄に外部キーの記載が無くても付ける。人に聞かない。check 制約・一意制約は、仕様書の制約欄にあるものだけを付ける（無いものは `docs/schema.md` の「仕様書から決まらないこと」で人に聞く）
- 理由：バリデーションを通らない書き込み（seed・コンソール・同時の書き込み）からもデータを守る。外部キー制約が無いと、参照先の無い行ができ、画面を開いたときに初めてエラーになる。付けないほうが都合のよい場面は、この規模のアプリには無い
- 他の案：制約なし → モデルを通らない入口で壊れたデータが入る

### B-6【提案】複数のレコードを更新する処理

- ケース：注文を作って残数を減らす、など
- 書き方：モデルのメソッドにまとめる。想定できる失敗（残数が足りない、もう締め切っている）は、先に確かめて false を返す。更新は `transaction` で囲み、中では `create!`・`update!` を使う。同時に変えられると困る行は `lock!` してから読む。親と子を `build` して一緒に `save` するときは、Rails が自動でまとめるので `transaction` は要らない

```ruby
def change_quantity(new_quantity)
  transaction do
    event.lock!
    return false if event.remaining + quantity < new_quantity

    update!(quantity: new_quantity)
    event.update!(remaining: event.remaining + quantity - new_quantity)
  end
  true
end
```

- 理由：途中で失敗したときに、半分だけ保存されない。`create`・`update` は失敗しても例外を出さないので、取り消されない。想定できる失敗を例外にすると、予期しないエラーと区別できなくなる
- 他の案：Controller に順番に書く → 途中の失敗で食い違う。`save!` して `rescue` で false を返す → 上の理由で採らない。コールバック（`after_save`）→ M-6
- 出典：本 1.18、5.5

### B-7【提案】日付・金額の表示

- ケース：日付・時刻・金額を画面に出す
- 書き方：日付は `l(order.held_on, format: :long)`（書式は `ja.yml`）。金額は `number_to_currency(order.total, precision: 0)`（「1,296円」の形。`unit: "¥"` を付けると、日本語の既定の書式では「1,296¥」と出る）
- 理由：書式が1か所で決まり、画面ごとにぶれない
- 他の案：`strftime` を画面ごとに書く → 書式が散らばる

### B-8【提案】名前空間ごとに基底の Controller を作る

- ケース：役割の名前空間（`Admin::`）や、ネストしたリソースの名前空間（`Orders::`）
- 書き方：その名前空間に `ApplicationController` を作り、配下の Controller はそれを継承する。共通の処理（ログインの確認、layout、親レコードの取得）はそこに置く

```ruby
class Orders::ApplicationController < ApplicationController
  before_action :set_order

  private

  def set_order
    @order = current_user.orders.find(params[:order_id])
  end
end
```

- 理由：配下の Controller に同じ取得を繰り返し書かずに済み、足すときも継承するだけで付け忘れない
- 他の案：配下の Controller ごとに `set_order` を書く → 同じコードが増え、1か所の書き忘れが権限の漏れになる
- 出典：本 3.3、3.11

### B-9【提案】セッションには ID だけを入れる

- ケース：ログインの状態などをセッションに持つ
- 書き方：セッションに入れるのは `user_id` などの ID だけ。ログインのときは `reset_session` してから入れる。ほかのデータは DB に置き、ログイン中の人を起点に取る
- 理由：Cookie のセッションは 4KB が上限。Cookie に入れたデータは、サーバー側で変えたり消したりしても古いまま残る
- 他の案：セッションにレコードや配列を入れる → 上の理由で採らない
- 出典：本 3.4（`reset_session` は本に記述なし。セッションの固定化を防ぐ Rails の一般的な書き方）

### B-10【提案】current_user を直接更新しない

- ケース：ログイン中の本人の情報を更新する
- 書き方：

```ruby
def update
  @user = User.find(current_user.id)
  if @user.update(user_params)
    redirect_to profile_path, notice: "更新しました"
  else
    render :edit, status: :unprocessable_content
  end
end
```

- 理由：`update` は失敗しても、入力された値がオブジェクトに残る。`current_user` を直接更新すると、ヘッダーの名前などに保存されていない値が出る
- 他の案：`current_user.update(user_params)` → 上の理由で採らない
- 出典：本 3.5

### B-11【提案】属性の編集とイベントを分ける

- ケース：入金確認・発送・公開など、状態を進める操作
- 書き方：「属性の編集」は `update`、「イベント」はサブリソースの `create`（B-2）。目的の違う更新を1つの `update` に混ぜない
- 理由：更新ごとに、許すパラメータ・確かめる条件・成功後の移動先が違う。混ぜると `update` の中に `params` を見る分岐が増える
- 他の案：`update` の中で `if params[:status] … elsif …` と分岐する → 上の理由で採らない
- 出典：本 3.8

### B-12【提案】index に作成フォームを同居させない

- ケース：一覧の画面から直接作りたい
- 書き方：フォームは new の画面に置く。一覧に出す必要があるとき（機能テンプレに指定があるとき）は、Turbo Frame で new を埋め込む：`<%= turbo_frame_tag "turbo_new_task", src: new_task_path %>`。失敗時は `render :new, status: :unprocessable_content`
- 理由：保存に失敗したときに index を描き直すと、一覧の取得（検索やページ送りの条件まで）を create にも書くことになる
- 他の案：create の失敗で `render :index` → 上の理由で採らない
- 出典：本 3.12

### B-13【提案】ログイン・ログアウト

- ケース：ログインのある課題（役割ごとに、モデルと名前空間を分ける。M-2、B-4）
- 書き方：`has_secure_password` と、単数のリソース `session` の new／create／destroy。メールアドレスとパスワードのどちらが違っても、同じ文言を返す。失敗は項目に結び付かないので `flash.now[:alert]`

```ruby
# config/routes.rb
resource :session, only: %i[new create destroy]

# app/models/user.rb
has_secure_password
normalizes :email, with: ->(email) { email.strip.downcase }

# app/controllers/application_controller.rb
before_action :require_login
helper_method :current_user

private

def current_user
  @current_user ||= User.find_by(id: session[:user_id])
end

def require_login
  redirect_to new_session_path, alert: "ログインしてください" if current_user.nil?
end

# app/controllers/sessions_controller.rb
class SessionsController < ApplicationController
  skip_before_action :require_login, only: %i[new create]

  def new
  end

  def create
    user = User.authenticate_by(email: params[:email], password: params[:password])
    if user
      reset_session
      session[:user_id] = user.id
      redirect_to root_path, notice: "ログインしました"
    else
      flash.now[:alert] = "メールアドレスまたはパスワードが違います"
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    reset_session
    redirect_to new_session_path, notice: "ログアウトしました", status: :see_other
  end
end
```

  移動先・文言・ログインに使う項目は、機能テンプレと `docs/base.md` に従う。別の役割（管理者など）は、その名前空間に同じ形で作り、セッションのキーを分ける（`session[:admin_id]`、`current_admin`）
- 理由：`authenticate_by` は、利用者がいないときもパスワードの照合と同じ時間をかけるので、登録の有無を応答の速さから推測されない。文言を分けると、登録されているメールアドレスが分かる。`reset_session` は、ログイン前のセッション ID を使い回させない。`session[:user_id]` は nil になりうるので `find_by` を使う（C-3）
- 他の案：devise → 中で何をしているかを説明しきれない。`rails generate authentication` → Session モデル・Current・パスワード再設定まで作られ、仕様書にないものが増える。`find_by` と `authenticate` を分けて書く → 利用者がいないときだけ速く返る
- 出典：本 3.4、5.3、5.14（`authenticate_by` と `reset_session` は本に記述なし。Rails の機能）

### B-14【提案】規約で決まる名前

- ケース：モデル・コントローラー・URL・ファイルなどの名前を付ける
- 書き方：`docs/schema.md` のテーブル名・カラム名から、Rails の規約で決まる名前は、そのまま使う。人に聞かない

| 決まるもの | 例（テーブル `daily_menus`、管理者の名前空間 `admin`） |
|---|---|
| モデル・ファイル・model spec・ファクトリ | `DailyMenu`、`app/models/daily_menu.rb`、`spec/models/daily_menu_spec.rb`、`spec/factories/daily_menus.rb` |
| 関連・外部キー | `belongs_to :bento`、`has_many :daily_menus`、`bento_id` |
| 7アクションの URL・コントローラー・view | `resources :daily_menus`、`DailyMenusController`、`app/views/daily_menus/index.html.erb`（管理者は `namespace :admin`、`Admin::DailyMenusController`） |
| system spec | `spec/system/daily_menus_spec.rb`（管理者は `spec/system/admin/daily_menus_spec.rb`） |
| `params.expect` のキー・locale のキー | `daily_menu: %i[...]`、`activerecord.attributes.daily_menu.<カラム>` |

  規約から決まらない名前（7アクションに収まらない操作のコントローラー、scope・メソッド、enum の値、CSS の部品）は、機能テンプレに従う。無ければ止まる
- 理由：規約どおりの名前は、テーブル名を知っていれば誰でも場所を当てられ、決める手間も説明も要らない
- 他の案：機能ごとに名前を決める → 決めることが増え、テーブルと名前がずれる

---

## 9. インフラ（開発環境・本番・CI）

ベース作り（`build-base`）で、この章のとおりに作る。課題ごとに変わるのは `<アプリ名>`（英小文字とアンダースコア）だけ。
画像のアップロード（Active Storage）を使うかどうかで変わる所は、「画像を使うとき」と書いてある。

### I-1【提案】Rails アプリを作る

- ケース：リポジトリに Rails アプリがまだ無い
- 書き方：

```sh
rails new . --name=<アプリ名> --database=postgresql --skip-test --skip-jbuilder --skip-solid --skip-kamal --skip-action-mailbox --skip-action-text
```

  Ruby は `.ruby-version` に 3.3 系の最新、Rails は 8.1 系。アセットは Propshaft、JS は importmap（どちらも既定）
- 理由：テストは RSpec で書くので Rails 標準のテストを作らない。JSON の API、Solid（Queue・Cache・Cable）、Kamal、メールの受信、リッチテキストは使わないので、最初から入れない
- 他の案：既定のまま作ってあとで外す → 使わない設定とテーブルが残り、全部を説明できなくなる

### I-2【提案】開発の DB は Docker、Rails は手元で動かす

- ケース：開発環境
- 書き方：`compose.yaml` に PostgreSQL だけを書く。Rails は手元の Ruby で動かす（`bin/dev`）

```yaml
name: <アプリ名>
services:
  db:
    image: postgres:17
    environment:
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres
    ports:
      - "5432:5432"
    volumes:
      - db_data:/var/lib/postgresql/data

volumes:
  db_data:
```

  起動は `docker compose up -d`、初回は続けて `bin/setup --skip-server`
- 理由：DB は本番と同じ PostgreSQL 17 にそろえる。Rails を手元で動かすと、rspec・rubocop・Hook がコンテナを挟まずに速く動く
- 他の案：Rails もコンテナで動かす → コマンドがすべて `docker compose exec` 経由になり、Hook と system spec（Chrome）の設定が増える。SQLite → 本番と DB が違い、制約や型の動きがずれる

### I-3【提案】database.yml

- ケース：DB の接続設定
- 書き方：

```erb
<% worktree_suffix = Rails.root.join(".git").file? ? "_#{Rails.root.basename.to_s.gsub(/\W/, "_")}" : "" %>

default: &default
  adapter: postgresql
  encoding: unicode
  max_connections: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>
  host: <%= ENV.fetch("DATABASE_HOST") { "localhost" } %>
  username: <%= ENV.fetch("DATABASE_USERNAME") { "postgres" } %>
  password: <%= ENV.fetch("DATABASE_PASSWORD") { "postgres" } %>

development:
  <<: *default
  database: <アプリ名>_development<%= worktree_suffix %>

test:
  <<: *default
  database: <アプリ名>_test<%= worktree_suffix %>

production:
  <<: *default
  database: <アプリ名>_production
```

- 理由：git worktree の中では `.git` がファイルになるので、それを見て DB 名にフォルダ名を足す。並列の worktree が同じ DB を取り合わない。本番は `DATABASE_URL` が優先される
- 他の案：worktree ごとに環境変数で DB 名を渡す → 渡し忘れると、別の機能のテストがデータを消し合う

### I-4【提案】config/application.rb の設定

- ケース：アプリ全体の設定
- 書き方：

```ruby
config.time_zone = "Tokyo"
config.i18n.default_locale = :ja
config.i18n.available_locales = %i[ja en]
config.action_view.field_error_proc = proc { |html_tag, _instance| html_tag }

config.generators.system_tests = nil
config.generators do |g|
  g.test_framework :rspec, view_specs: false, helper_specs: false, routing_specs: false,
                           request_specs: false, controller_specs: false
  g.fixture_replacement :factory_bot, dir: "spec/factories"
  g.helper false
  g.assets false
end
```

  ヘルパーとその spec は generator で作らず、機能テンプレに書かれたものだけを手で作る（U-9、C-4）。

- 理由：日時と文言を日本向けにそろえる。`field_error_proc` の既定は、エラーのある入力欄を `div` で包むので、ラベルと欄の並びが崩れる（エラーは V-5 で出す）。generator が使わないファイル（空の helper・spec）を作らないようにする
- 他の案：既定のまま → 時刻が UTC、メッセージが英語、空のファイルが増える

### I-5【提案】Gemfile に足すもの

- ケース：`rails new` のあとに足す gem
- 書き方：

```ruby
gem "rails-i18n"
gem "bcrypt"

group :development, :test do
  gem "bullet"
  gem "factory_bot_rails"
  gem "rspec-rails"
  gem "rubocop", require: false
  gem "rubocop-capybara", require: false
  gem "rubocop-factory_bot", require: false
  gem "rubocop-performance", require: false
  gem "rubocop-rails", require: false
  gem "rubocop-rspec", require: false
  gem "rubocop-rspec_rails", require: false
end

group :test do
  gem "capybara"
  gem "selenium-webdriver"
end
```

  画像を使うとき（U-8）：`gem "image_processing"` と `gem "ruby-vips"` を足し、`bin/rails active_storage:install` でテーブルを作る。`rubocop-rails-omakase` は外す。`bullet` は `config/environments/development.rb` と `test.rb` の `config.after_initialize` で `Bullet.enable = true`、test では `Bullet.raise = true`（N+1 があるとテストが落ちる）にする。これ以外の gem は足さない。足す gem にはバージョンを指定しない（`rails new` が書いた指定はそのまま残す）
- 理由：日本語のメッセージ（`rails-i18n`）、パスワードのハッシュ化（`bcrypt`）、N+1 の検出（`bullet`）、テストと Lint。バージョンを固定すると、バグや脆弱性の修正が入らなくなる（本 1.16、5.7）。どれも自分で書くより確実で、説明できる範囲
- 他の案：devise → 画面・ルート・テーブルが gem の中にでき、全コードを説明できなくなる

### I-6【提案】.rubocop.yml

- ケース：Lint の設定
- 書き方：

```yaml
plugins:
  - rubocop-capybara
  - rubocop-factory_bot
  - rubocop-performance
  - rubocop-rails
  - rubocop-rspec
  - rubocop-rspec_rails

AllCops:
  NewCops: enable
  Exclude:
    - "bin/*"
    - "db/*schema.rb"
    - "node_modules/**/*"
    - "tmp/**/*"
    - "vendor/**/*"

Style/StringLiterals:
  EnforcedStyle: double_quotes

Style/StringLiteralsInInterpolation:
  EnforcedStyle: double_quotes

Style/Documentation:
  Enabled: false

Style/FrozenStringLiteralComment:
  Enabled: false

# migration は、テーブルのカラムを1つのメソッドに並べるので長くなる。
# Rails が作る migration（Active Storage）もそのまま置く
Metrics/MethodLength:
  Exclude:
    - "db/migrate/*"

Metrics/AbcSize:
  Exclude:
    - "db/migrate/*"

# 環境ごとの設定は、Rails が作った1つのブロックに設定を並べる形のまま使う
Metrics/BlockLength:
  Exclude:
    - "config/environments/*"

# 役割のモデル（Admin）がクラスなので、module Admin で包む書き方は「Admin is not a module」で起動しない。
# 名前空間のあるクラスは、1行の書き方（class Admin::FooController）にそろえる
Style/ClassAndModuleChildren:
  EnforcedStyle: compact
  Exclude:
    - "config/application.rb" # Rails が作った形（module Hirudoki の定義そのもの）

# flash の文言は、コントローラーに直接書く（docs/patterns.md B-13、FL-1）。
# 日本語だけのアプリなので、文言が処理の隣にあるほうが読める
Rails/I18nLocaleTexts:
  Enabled: false

# system spec は、画面の操作（入力・クリック）を it の中に並べる（docs/patterns.md T-2、T-4）。
# 入力欄が4つあれば、それだけで5行を超える
RSpec/ExampleLength:
  Exclude:
    - "spec/system/**/*"
```

  ほかのルールを外すときは、理由をコメントに書き、人に確認してから外す
- 理由：全部有効から始め、合わないものだけ理由を書いて外す。外した理由が残る
- 他の案：`rubocop-rails-omakase` → ルールが少なく、書き方のぶれを止めきれない

### I-7【提案】system spec の土台

- ケース：system spec を動かす設定
- 書き方：`spec/support/system.rb` に書く。ヘッドレスの Chrome を使い、画面の幅は Chrome の端末エミュレーションで決める（SP は 390×844、PC 幅だけで使う画面は 1440×900）

```ruby
RSpec.configure do |config|
  config.before(:each, type: :system) do
    driven_by :selenium, using: :headless_chrome, screen_size: [1440, 900]
    page.driver.browser.execute_cdp(
      "Emulation.setDeviceMetricsOverride", width: 390, height: 844, deviceScaleFactor: 1, mobile: true
    )
  end
end
```

  `spec/rails_helper.rb` で `spec/support/**/*.rb` を読み込み、`config.include FactoryBot::Syntax::Methods` と `config.include ActiveSupport::Testing::TimeHelpers` を足す
- 理由：ヘッドレスの Chrome は窓の幅を 500px より狭くできないので、窓の大きさではなくエミュレーションで SP 幅にする
- 他の案：`rack_test` → JS（Turbo の確認ダイアログなど）が動かない

### I-8【提案】本番は Render（Docker）

- ケース：デプロイ
- 書き方：`rails new` が作った `Dockerfile` と `bin/docker-entrypoint` をそのまま使う（起動のときに `db:prepare` が走り、最初の1回は seed も入る）。`render.yaml` を足す

```yaml
services:
  - type: web
    name: <アプリ名>
    runtime: docker
    region: singapore
    plan: 0.5c-512mb
    healthCheckPath: /up
    envVars:
      - key: DATABASE_URL
        fromDatabase:
          name: <アプリ名>-db
          property: connectionString
      - key: SECRET_KEY_BASE
        generateValue: true
      - key: HTTP_PORT
        value: 10000

databases:
  - name: <アプリ名>-db
    region: singapore
    plan: 0.1c-256mb
    postgresMajorVersion: "17"
    diskSizeGB: 5
    ipAllowList: []
```

  画像を使うとき：web の下に `disk`（`mountPath: /rails/storage`、`sizeGB: 1`）を足し、`Dockerfile` の `apt-get install` に `libvips` を足す。`config/environments/production.rb` は `config.active_storage.service = :local`。CI（I-9）の手順にも `sudo apt-get install -y libvips` を足す。手元は `brew install vips`
- 理由：有料プランはスリープせず、DB が消えない。Render は外からの通信をポート 10000 に渡すので、Thruster を 10000 で待ち受けさせる。`ipAllowList: []` で、DB は Render の中からだけつながる。`diskSizeGB` を書かないと 15GB になり、あとから減らせない
- 他の案：Heroku → ファイルが残らないので、画像に S3 が要る。Fly.io → 管理された PostgreSQL が割高。Kamal → サーバーを自分で用意することになる

### I-9【提案】CI

- ケース：PR ごとの自動チェック
- 書き方：`config/ci.rb`（`bin/ci` で動く）に手順を書き、GitHub Actions はそれを呼ぶだけにする

```ruby
CI.run do
  step "Setup", "bin/setup --skip-server"
  step "Setup: test DB", "bin/rails db:test:prepare"
  step "Style: Ruby", "bin/rubocop"
  step "Tests: RSpec", "bundle exec rspec"
  step "Security: Gem audit", "bin/bundler-audit"
  step "Security: Importmap vulnerability audit", "bin/importmap audit"
  step "Security: Brakeman code analysis", "bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error --enable UnscopedFind"
end
```

  `.github/workflows/ci.yml` は、`pull_request` で動かし、`services` に `postgres:17`（`POSTGRES_HOST_AUTH_METHOD: trust`）、環境変数に `RAILS_ENV: test`・`DATABASE_HOST: localhost`・`DATABASE_USERNAME: postgres`、手順は `actions/checkout` → `ruby/setup-ruby`（`bundler-cache: true`）→ `bin/ci`
- 理由：手元と CI が同じ手順を動かすので、「手元では通る」が起きない。Brakeman の Unscoped Find は、テーブル全体から直接 find している所を警告する（本 3.9。B-4）
- 他の案：workflow に手順を直接書く → 手元と CI で手順が二重になり、ずれる

---

## 10. モデル・DB

### M-1【提案】中間テーブルは関係の意味で名付ける

- ケース：多対多をつなぐモデル
- 書き方：`UserItem` ではなく、関係を表す名前にする（`Favorite`、`Subscription`）。名前は機能テンプレに従う
- 理由：構造だけの名前は、読むたびに意味へ言い換えることになる。同じ2つの間に別の関係を足すと名前がぶつかる
- 他の案：`UserItem` → 上の理由で採らない
- 出典：本 1.1

### M-2【提案】役割が違う人はモデルを分ける

- ケース：一般のユーザーと管理者
- 書き方：別のモデル・別のテーブルにする（`User` と `Admin`）。一般のユーザーが管理者に昇格する仕様があるときだけ、同じモデルにすることを人が決める
- 理由：フラグで見分けると、判定を1か所間違えただけで一般のユーザーが管理者になる。持つ項目も、できることも違う
- 他の案：`users.admin` のフラグ → 上の理由で採らない
- 出典：本 1.2

### M-3【提案】デフォルト値は DB か attribute で決める

- ケース：カラムの初期値
- 書き方：DB の `default:`（B-5）か、モデルの `attribute :status, :string, default: "ordered"`
- 理由：画面・seed・コンソールのどこから作っても同じ値になる
- 他の案：コールバックで入れる → 作り方によって抜ける（M-6）
- 出典：本 1.4（本の例は gem enumerize。ここでは Rails の enum を使う）

### M-4【提案】マイグレーションの中でモデルを使わない

- ケース：既存のデータを直すマイグレーション
- 書き方：単純な更新は `execute` で SQL を書く。複雑な修正は、マイグレーションに入れずに止まって人に確認する
- 理由：モデルは、あとで名前・バリデーション・カラムが変わる。昔のマイグレーションが動かなくなる
- 他の案：`Item.all.each { … }` をマイグレーションに書く → 上の理由で採らない
- 出典：本 1.5

### M-5【提案】集計と値の抜き出しは DB でやる

- ケース：1つの列だけ要る、件数や合計を出す
- 書き方：`Item.pluck(:name)`、`Order.group(:status).count`、`orders.sum(:total)`。すでに読み込んだレコード（preload 済み）なら `map` でよい
- 理由：全件のオブジェクトを作ると、件数に比例してメモリと時間を使う。件数の少ない開発環境では気づけない
- 他の案：`Item.all.map(&:name)`、`group_by` して数える → 上の理由で採らない
- 出典：本 1.6

### M-6【提案】コールバックは、そのモデルだけで完結する整形に限る

- ケース：保存の前後に何かをしたい
- 書き方：使ってよいのは、保存前の値の整形だけ（`normalizes`（V-4）、別の属性から値を作る `before_validation`）。関連レコードの作成はモデルの名前の付いたメソッド（B-6）、通知・メールは Controller（M-13）
- 理由：コールバックに書くと、テストのデータ作成や seed でも動き、`save` だけ見ても何が起きるかが分からない
- 他の案：`after_create` で通知や関連レコードの作成 → 上の理由で採らない
- 出典：本 1.9、3.10

### M-7【提案】dependent の選び方

- ケース：has_many の親を消したときの子の扱い
- 書き方：消えると困る記録（注文・請求など）には `dependent: :destroy` を付けない。機能テンプレの指定どおりに `:restrict_with_error`（F-6）、`:nullify`、または消さずに状態を持つ形にする。親と一体のものだけ `:destroy`
- 理由：親と一緒に記録が消えると、集計や問い合わせの対応が狂う
- 他の案：何にでも `dependent: :destroy` → 上の理由で採らない
- 出典：本 1.12

### M-8【提案】「〜を持つ親」はサブクエリで取る

- ケース：子の条件で親を絞る
- 書き方：`Author.where(id: Book.published.select(:author_id))`。書いたクエリは `to_sql` かログで確かめる
- 理由：has_many に `joins` すると、子の数だけ親が重複する。子が1件のテストでは気づけない
- 他の案：`joins` と `distinct` → 増えた行をあとから削るので遅い
- 出典：本 1.13

### M-9【提案】preload した関連に、クエリを重ねない

- ケース：一覧のループの中で関連を使う
- 書き方：ループの中で関連に scope・`where`・`order`・`exists?`・`count` を呼ばない。絞り込み・並べ替えが要るなら、scope 付きの関連を定義して preload する：`has_many :recent_orders, -> { order(created_at: :desc) }, class_name: "Order"`。有無は `present?`、件数は `size`
- 理由：読み込み済みでも、scope・`exists?`・`count` はもう一度クエリを出す。行の数だけクエリが出る
- 他の案：ビューで `user.orders.recent.each` → 上の理由で採らない
- 出典：本 1.16

### M-10【提案】モデルにない概念は、app/models の普通のクラスにする

- ケース：モデルが、本来の責務でない知識（外部 API の呼び方、料金の計算の細かい規則、CSV の組み立て）を持ち始めた
- 書き方：`app/models` の下に、テーブルのない普通のクラスを作る。名前は業務の名詞か役割を表す名詞にする（`ConsumptionTax`、`ReviewSummaryGenerator`）。作るのは、機能テンプレの「3. model」に名前が書かれているクラスだけ。無ければ止まる
- 理由：概念がクラスになると、変更が1か所で済み、単独でテストでき、ほかのモデルからも使える
- 他の案：`app/services` と `〜Service` → 設計思想で採らない（Hook が止める）。モデルに詰め込む → モデルが知りすぎて大きくなる
- 出典：本 1.15、5.11

### M-11【提案】Job は薄くする

- ケース：Job を書くとき（機能テンプレにあるときだけ）
- 書き方：`perform` はモデルのメソッドを呼ぶだけにする：`def perform(order) = order.complete!`
- 理由：Job に処理を書くと、画面やコンソールから同じ処理を使えず、重複する。モデルなら単体でテストできる
- 他の案：`perform` の中に更新の処理を書く → 上の理由で採らない
- 出典：本 1.17

### M-12【提案】件数が増えるループは find_each

- ケース：全件を順に処理する（seed、集計、一括の更新）
- 書き方：`User.find_each { |user| … }`。id 順になるので、順番に依存しない処理だけに使う
- 理由：`each` は全件を一度にメモリに読み込む。`find_each` は 1,000 件ずつ読む
- 他の案：`User.all.each` → 上の理由で採らない
- 出典：本 1.19

### M-13【提案】メール・外部 API の呼び出し

- ケース：メール送信、通知、外部 API（機能テンプレにあるときだけ）
- 書き方：保存の処理に埋め込まず、Controller で保存が成功したあとに呼ぶ。結果を画面に返す必要のないものは `deliver_later` などで非同期にする。同期で呼ぶものは、その API の例外だけを `rescue` し（なぜ例外で扱うかをコメントに書く）、`flash.now[:alert]` と `render` で画面に戻す
- 理由：相手の障害で 500 になると、保存は成功しているのに失敗に見え、やり直される。外部への副作用は取り消せず、送りたくない場面（管理者の修正、データの修正）もある
- 他の案：モデルの保存のメソッドやコールバックで送る → 上の理由で採らない
- 出典：本 1.20、3.10、5.5

### M-14【提案】条件は軽い判定を先に書く

- ケース：`&&` でつなぐ条件に、クエリや外部 API が入る
- 書き方：軽い判定を左に、クエリを含む判定を右に書く：`user.active? && orders.where(…).sum(:amount) > 1000`
- 理由：`&&` は左が偽なら右を評価しないので、要らないクエリが出ない
- 他の案：重い判定を左に書く → 上の理由で採らない
- 出典：本 1.14

---

## 11. コード全般

### C-1【提案】seed は create!

- ケース：`db/seeds.rb` でデータを入れる
- 書き方：`create!` を使う。何度動かしても増えないように `find_or_create_by!` で書く
- 理由：`create` は失敗しても例外を出さないので、seed が正常に終わったのにデータが無い状態になる
- 他の案：`create`・`save` → 上の理由で採らない
- 出典：本 5.1（`find_or_create_by!` は本に記述なし。I-8 で起動のたびに seed が走りうるため）

### C-2【提案】環境の違い

- ケース：環境ごとに変わる値、環境で変えたい動き
- 書き方：コードの中で `Rails.env` を見て分岐しない。環境ごとの値は `config/` の設定の中で `ENV.fetch` して読み、アプリのコードで `ENV` を直接読まない。DB は開発・テスト・本番で同じ種類とバージョンにする（I-2）
- 理由：本番でしか通らないコードは、本番でしか不具合に気づけない。`ENV[...]` の直接参照は、設定を忘れても実行されるまで気づけない
- 他の案：`if Rails.env.production?`、`ENV["KEY"]` をモデルや Controller に書く → 上の理由で採らない
- 出典：本 5.2

### C-3【提案】なんとなくの nil 対策を書かない

- ケース：`&.`、`return if x.nil?`、`presence`、`try`
- 書き方：本当に nil になりうる値にだけ使う。必須の値は NOT NULL で保証する（B-5）。ログイン必須の画面で `current_user&.` と書かない
- 理由：全部に付けると、どの値が nil になりうるのかが分からなくなる。要らない `&.` は、ログインの確認の書き忘れのようなバグをエラーにせず隠す
- 他の案：`current_user&.name&.truncate(20)` → 上の理由で採らない
- 出典：本 5.3

### C-4【提案】空のファイルを残さない

- ケース：generator が作ったファイル
- 書き方：中身の無い helper・spec・CSS は消す。generator は作らない設定にしてある（I-4）
- 理由：ファイルがあると、中身があると思って開くことになる
- 他の案：空のまま残す → 上の理由で採らない
- 出典：本 5.4

### C-5【提案】想定できる失敗を、例外で処理しない

- ケース：保存の失敗、条件を満たさない操作
- 書き方：先に確かめて、`save` の真偽や false で分岐する（F-2、F-6、B-6）。`rescue` を使うのは、先に確かめようのない失敗（外部 API・ネットワーク）だけ（M-13）。使うときは、なぜ例外で扱うかをコメントに書く
- 理由：想定できる失敗を `rescue` すると、予期しないエラーと区別できなくなる。広く `rescue` すると、どの行で失敗したかが分からない
- 他の案：`save!` して `rescue ActiveRecord::RecordInvalid` → 上の理由で採らない
- 出典：本 5.5

### C-6【提案】send でメソッド名を組み立てない

- ケース：値によって呼ぶメソッドを変える
- 書き方：`case` で明示的に分岐し、想定外の値は `ArgumentError` にする
- 理由：名前を組み立てると、検索しても呼んでいる場所が見つからず、不要なメソッドを消せない。外から来た値で組み立てると、意図しないメソッドを呼ばれる
- 他の案：`send("generate_#{type}")`、`public_send` → 上の理由で採らない
- 出典：本 5.6

### C-7【提案】ライブラリがもう持っている機能を書き直さない

- ケース：実装の前
- 書き方：Rails と、入っている gem（I-5）の機能で書けるかを先に確かめる。パターン集の書き方がそれに当たる。gem のバージョンは固定しない（I-5）
- 理由：自分で書き直すと、読む人が「標準では書けない特別な理由がある」と考える
- 他の案：`map` で選択肢を組み立てる、Stimulus でボタンを無効化する（F-4）など → 上の理由で採らない
- 出典：本 5.7、5.13

### C-8【提案】each と貯める変数を組み合わせない

- ケース：配列を変換・絞り込み・合計する
- 書き方：`map`・`filter_map`・`select`・`sum` などを使う
- 理由：何をしているかがメソッド名で分かり、変数の初期化と更新を書き間違えない
- 他の案：`result = []` と `each` で `<<` → 上の理由で採らない
- 出典：本 5.8

### C-9【提案】今使わないものを書かない（YAGNI）

- ケース：すべての実装
- 書き方：機能テンプレの行に対応しないコード・カラム・関連・メソッド・引数を書かない。「あとで要りそう」で足さない
- 理由：使われていないコードは、読む人に疑問を生み、直す手間とバグのもとになる
- 他の案：将来のための関連や抽象化 → 上の理由で採らない
- 出典：本 5.9

### C-10【提案】命名

- ケース：名前を付ける（名前は機能テンプレに従う。テンプレに無い private メソッドなどはこの規則で付ける）
- 書き方：中身を読まなくても処理が分かる具体的な名前にする。値を返すメソッドは名詞、真偽は `?`、副作用があるものは動詞、例外を出すものは `!`。配列は複数形。カラムは、日付は「過去形＋`_on`」、日時は「過去形＋`_at`」、真偽は true の状態が分かる名前（`approved`。`approve_flg` にしない）。カスタムバリデーションは、何を確かめるかが分かる名前（`image_must_be_allowed_content_type`）。モデルは単数、Controller とテーブルは複数
- 理由：コードは書くより読む時間のほうが長い。読みやすさの大半は名前で決まる
- 他の案：`check_image`、`do_process`、`data`、`xxx_list` → 何をするかが名前から分からない
- 出典：本 5.10

### C-11【提案】1つのメソッドには1つの役割

- ケース：メソッドを書く
- 書き方：名前と中身を一致させる。`set_item` は取得だけをし、ほかの更新を混ぜない。どちらも単純な処理なら、無理に分けなくてよい
- 理由：名前と中身がずれると、読み違いと不具合が増える
- 他の案：`set_item` の中で関連レコードも作る → 上の理由で採らない
- 出典：本 5.11

### C-12【提案】else のある分岐は肯定形で書く

- ケース：`if … else`
- 書き方：`if order.paid? … else … end` のように、肯定の条件を先に書く。else の無い単独の条件は `unless` や否定形のメソッドでよい
- 理由：否定の条件は頭の中で反転して読むことになり、`||`・`unless` と組み合わさると読み違える
- 他の案：`unless a || b … else`、`if order.unpaid? … else` → 上の理由で採らない
- 出典：本 5.12

### C-13【提案】禁止リストより許可リスト

- ケース：対象を限定する指定（`before_action`、パラメータ、ファイルの種類、routes）
- 書き方：`only:` で対象を並べる。`except:` を使わない
- 理由：禁止リストは、足したときにリストの更新を忘れると、守られないものができる。許可リストは、忘れても守られる側に倒れる
- 他の案：`skip_before_action …, except: %i[create]` → 上の理由で採らない
- 出典：本 5.14

### C-14【提案】外から呼ばないメソッドは private

- ケース：すべてのクラス
- 書き方：そのクラスの中でしか使わないメソッドは `private` の下に置く
- 理由：public のままだと、変えるときに呼んでいる場所を全部確かめることになる
- 他の案：全部 public → 上の理由で採らない
- 出典：本 5.15

### C-15【提案】コメントは、コードで表せなかった理由だけ

- ケース：コメントを書く
- 書き方：コードの動きを説明するコメントは書かない。書くのは、パターン集が指定している所だけ（`rescue` を使う理由（C-5）、外した rubocop のルールの理由（I-6））。接頭辞に `NOTE:` を付ける
- 理由：動きの説明はコードと重複し、コードだけ直すと食い違う。なぜそう書いたかは、パターン集の「理由」にある
- 他の案：`# 合計を返す` のような説明 → 上の理由で採らない
- 出典：本 5.16

---

## 付録：本との対応表

『コードレビューで学ぶ Ruby on Rails 第三版』の節と、パターンの ID の対応。面談で「なぜそう書いたか」を説明するときに、節から引く。

| 節 | 題 | パターン |
|---|---|---|
| 1.1 | 中間テーブルのモデルは関係性を表す命名をする | M-1 |
| 1.2 | 一般ユーザーと管理者ユーザーでモデルを分けるべき？ | M-2、B-4 |
| 1.3 | default_scope は使わない | L-1 |
| 1.4 | デフォルト値の定義には attribute メソッドを使おう | M-3、B-5 |
| 1.5 | マイグレーションの中でモデルを参照しない | M-4 |
| 1.6 | データベースで処理をする | M-5 |
| 1.7 | has_many 関連には eager_load よりも preload を使う | L-6 |
| 1.8 | データベースに制約を設定する | V-1、B-5 |
| 1.9 | コールバックは常用しない | M-6、V-4 |
| 1.10 | scope では ActiveRecord::Relation を返す | L-2、L-3 |
| 1.11 | 現在時刻に依存しないモデルにする | T-6 |
| 1.12 | dependent: :destroy は適切か？ | M-7、F-6 |
| 1.13 | 実行される SQL を把握しよう | M-8、L-6 |
| 1.14 | 条件は処理が軽い順番で書こう | M-14 |
| 1.15 | テーブルにない概念を見つけ出してクラスにする | M-10 |
| 1.16 | preload した association をそのまま使おう | M-9、I-5（bullet） |
| 1.17 | ジョブは薄くしよう | M-11 |
| 1.18 | トランザクションを使ってデータ整合性を守る | B-6 |
| 1.19 | 大量データを処理する場合は find_each を使おう | M-12 |
| 1.20 | 外部 API の呼び出しは失敗に備える | M-13 |
| 1.21 | バリデーションは最初から厳しくしよう | V-1、V-2 |
| 2.1 | ビューに複雑なロジックを書かない | U-9、U-7、B-3 |
| 2.2 | ビューのレイアウトファイルを分割する | LY-6 |
| 2.3 | コンポーネントのルート要素は 1 つにする | U-10、V-5、FL-4 |
| 2.4 | 使えない機能は非表示にせず非活性にする | U-11、F-6 |
| 2.5 | I18n は絶対キーで指定する | U-12 |
| 2.6 | CSS クラス名は動的に組み立てない | U-7、FL-4 |
| 2.7 | 「詳細」というリンクを作らない | U-13、U-3 |
| 2.8 | パーシャルのルート要素にマージンを使わない | U-10 |
| 2.9 | HTML タグを見た目の調整に使わない | U-14、LY-5 |
| 2.10 | Stimulus コントローラーは配下の DOM のみさわる | U-15 |
| 2.11 | GET 以外のリクエストには button_to を使う | F-5、U-2、U-15 |
| 2.12 | 時間、日付のフォーマットには I18n.l を使おう | B-7 |
| 2.13 | Turbo に使う ID には turbo_ プレフィックスをつけよう | U-16 |
| 3.1 | resources を利用して RESTful なルーティングをする | B-1、B-2 |
| 3.2 | コントローラーにモデルの知識を持たせない | B-3 |
| 3.3 | 名前空間ごとに基底コントローラーを作る | B-8 |
| 3.4 | セッションの利用は最小限に | B-9 |
| 3.5 | current_user を直接更新しない | B-10 |
| 3.6 | 一覧を取得する際には order をつける | L-1 |
| 3.7 | ルーティングをネストしたら module も設定する | B-1 |
| 3.8 | モデルと URL は切り離して考える | B-2、B-11 |
| 3.9 | 安全にオブジェクトを取得する | B-4、I-9（Pundit は必要なときに人が決める。B-4 に記載） |
| 3.10 | 保存とメール送信は処理を分ける | M-13、M-6、B-3 |
| 3.11 | 管理者と一般ユーザーの namespace は分ける | B-4、B-8 |
| 3.12 | まずは 7 つの基本アクションで作れないか考える | B-2、B-12、F-2 |
| 3.13 | 削除は destroy! を使う | F-7、F-6 |
| 3.14 | 単一のリソースには resource を使う | B-1 |
| 4.1 | describe/context/it でテスト対象を表現する | T-8 |
| 4.2 | テストの説明は具体的に書く | T-8 |
| 4.3 | テストコード単体で期待値の根拠を示す | T-2、T-7 |
| 4.4 | システムテストでは操作後の結果まで確認しよう | T-4、T-1 |
| 4.5 | デザインに依存しないテストを書こう | T-4 |
| 4.6 | let/let! の代わりに before やローカル変数を使おう | T-2 |
| 4.7 | 入力値や期待値はベタ書きにする | T-2 |
| 4.8 | Rails 標準機能のテストを書かない | T-3 |
| 4.9 | FactoryBot の定義はバリデーションが通る最小限にする | T-7 |
| 4.10 | FactoryBot にデフォルト値を書かない | T-7 |
| 4.11 | factory_bot の trait を使って書く負担を減らす | T-7 |
| 4.12 | 「されないこと」だけの検証には注意が必要 | T-9 |
| 4.13 | it に「○○が正しいこと」と書くのは禁止 | T-8 |
| 4.14 | Strong Parameter の設定漏れを検知する | T-10（設定は未確認） |
| 4.15 | テストコードを準備、実行、検証で構造化しよう | T-2 |
| 4.16 | 分かりやすい評価値を使用する | T-7 |
| 4.17 | sleep は使ったら負け？ | T-4 |
| 4.18 | 不要な値はテストに含めない | T-7 |
| 4.19 | 効率よくテストを書く | T-1 |
| 5.1 | seed やスクリプトでのデータ登録は create!にしよう | C-1 |
| 5.2 | 環境間の差異を意識する | C-2、I-2 |
| 5.3 | 「なんとなく」の過剰な nil 対策をやめよう | C-3 |
| 5.4 | 空のファイルを残さない | C-4、I-4 |
| 5.5 | 例外を前提にした処理フローとしない | C-5、F-2、F-6、B-6 |
| 5.6 | send は使わない | C-6 |
| 5.7 | gem バージョンを固定しない | C-7、I-5 |
| 5.8 | Enumerable を活用する | C-8 |
| 5.9 | YAGNI | C-9 |
| 5.10 | 命名について | C-10、T-8、U-9 |
| 5.11 | 一つの役割だけ担わせる | C-11、M-10 |
| 5.12 | 条件分岐は肯定形で書こう | C-12、L-5 |
| 5.13 | ライブラリが提供する API を調べよう | C-7 |
| 5.14 | 禁止リストよりも許可リストを優先的に使おう | C-13、B-4、B-1 |
| 5.15 | 外部から呼ばれないメソッドには private をつけよう | C-14、B-3 |
| 5.16 | コメントには言い訳を書く | C-15 |
| 5.17 | 「好み」と「良し悪し」を混同させない | 対象外（レビューのやりとりの話） |
