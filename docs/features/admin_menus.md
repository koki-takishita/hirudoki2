# 管理：日別献立の管理（admin_menus）

- 仕様書の節：2-3、3-2、3-7、3-8、4（日別献立）
- 状態：実装済み（2026/12/20）
- 未登録日を検知する画面・一括登録の仕組み：作らない

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes


| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /admin/daily_menus` | `Admin::DailyMenusController#index` | 管理者 | B-1 |
| `GET /admin/daily_menus/new` | `Admin::DailyMenusController#new` | 管理者 | B-1 |
| `POST /admin/daily_menus` | `Admin::DailyMenusController#create` | 管理者 | B-1 |
| `GET /admin/daily_menus/:id/edit` | `Admin::DailyMenusController#edit` | 管理者 | B-1 |
| `PATCH /admin/daily_menus/:id` | `Admin::DailyMenusController#update` | 管理者 | B-1 |
| `DELETE /admin/daily_menus/:id` | `Admin::DailyMenusController#destroy` | 管理者 | B-1 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
namespace :admin do
  resources :daily_menus, only: %i[index new create edit update destroy]
end
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/admin/daily_menus_controller.rb` | index | 登録済みの `DailyMenu` を出す。並び順は、提供日の新しい順、同じ日は ID の新しい順（`order(served_on: :desc, id: :desc)`）。弁当は `preload(:bento)`。絞り込みは置かない。ページ送りは 20件（L-4） | L-1、L-6 |
| `app/controllers/admin/daily_menus_controller.rb` | new | 空の `DailyMenu` を作り、フォームを出す | F-1 |
| `app/controllers/admin/daily_menus_controller.rb` | create | 保存する。成功：一覧へ、flash は「献立を登録しました」。失敗：new を 422 で描く | F-2、FL-1、FL-2 |
| `app/controllers/admin/daily_menus_controller.rb` | edit | `DailyMenu.find(params.expect(:id))`（update・destroy も同じ。`params[:id]` は rubocop の `Rails/StrongParametersExpect` に当たる） | F-1、B-4 |
| `app/controllers/admin/daily_menus_controller.rb` | update | 更新する。成功：一覧へ、flash は「献立を更新しました」。失敗：edit を 422 で描く。変えられる項目は、提供日・弁当・提供数上限の3つとも（注文がある献立でも変えられる） | F-2、FL-1、FL-2 |
| `app/controllers/admin/daily_menus_controller.rb` | destroy | 削除する。成功：一覧へ、flash は「献立を削除しました」。注文が1件でもあって削除できないとき：一覧へ、alert はモデルのエラー（文言は Rails の既定「注文が存在しているので削除できません」） | F-6、FL-1、FL-3 |

受け取るパラメータ（`params.expect` に書くもの）：`daily_menu: %i[served_on bento_id capacity]`。編集で受け取る項目も同じ

## 3. model

### カラム

| モデル（テーブル） | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| `DailyMenu`（`daily_menus`） | `docs/schema.md` の「日別献立」のとおり | 同左 | 同左 | 同左 | 同左 |

### バリデーション

| モデル | 項目 | ルール（必須・長さ・範囲・形式・一意） | エラーメッセージ | パターン |
|---|---|---|---|---|
| `DailyMenu` | `served_on` | 必須。日付。登録できる範囲は制限しない（過去の日付も登録できる） | 既定 | V-1 |
| `DailyMenu` | `bento` | 必須。同じ提供日で一意 | 既定 | V-1 |
| `DailyMenu` | `bento`（販売フラグ） | 非販売の弁当は登録できない。登録のときと、編集で弁当を変えたときだけ確かめる（`validate :bento_must_be_on_sale, if: :bento_id_changed?`） | 「弁当は販売中のものを選んでください」（`ja.yml` の `activerecord.errors.models.daily_menu.attributes.bento.not_on_sale` に「は販売中のものを選んでください」） | U-8 と同じ `validate :〜` の形、V-6 |
| `DailyMenu` | `bento`（弁当タイプ） | 同じ提供日に、同じ弁当タイプの献立は1件まで。アプリケーション側の検証で表す（`docs/schema.md` の S1）。検証のメソッド名は `bento_type_must_be_unique_on_served_on` | 「弁当と同じ弁当タイプの献立が、この提供日に登録済みです」（`ja.yml` の `activerecord.errors.models.daily_menu.attributes.bento.bento_type_taken` に「と同じ弁当タイプの献立が、この提供日に登録済みです」） | U-8 と同じ `validate :〜` の形、V-6 |
| `DailyMenu` | `capacity` | 必須。整数。0以上999以下 | 既定 | V-1、V-2 |

### 関連

| モデル | 関連（`belongs_to`・`has_many` と `dependent:`） |
|---|---|
| `DailyMenu` | `belongs_to :bento` |
| `DailyMenu` | `has_many :orders, dependent: :restrict_with_error`（注文が1件でもある献立は削除できない。キャンセル済みの注文も数える） |

### scope・メソッド

| モデル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|
| `DailyMenu` | `selectable_bentos` | なし | 弁当の選択肢に出す `Bento`。販売中の弁当と、今の弁当（非販売になっていても）を、表示順（`display_order`）の小さい順、同じなら ID の小さい順で返す（`Bento.where(on_sale: true).or(Bento.where(id: bento_id)).order(:display_order, :id)`） | なし |

### テーブルのない普通のクラス（M-10）・ヘルパー（U-9）

作るものだけ書く。無ければ「なし」。ここにないクラス・ヘルパーは作らない。

| 種類（クラス ／ ヘルパー） | ファイル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|---|
| なし | なし | なし | なし | なし | なし |

## 4. views

仕様書にないものは作らない。画面ごとに、出すものを上から順に書く。

| 画面（ファイル） | 出すもの（項目・ボタン・リンク・文言。上から順） | 空のとき・エラーのときの表示 | SP 幅での形 | パターン |
|---|---|---|---|---|
| `app/views/admin/daily_menus/index.html.erb` | 見出し「日別献立」、登録画面へのリンク「＋ 献立を登録する」、献立の一覧（表。列は 提供日・弁当・弁当タイプ・提供数上限・操作。提供日の文字を編集へのリンクにする。注文数・残数は出さない。絞り込みは置かない）、削除ボタン「削除」（確認の文言「この献立を削除しますか？」）、ページ送り | 0件：「献立はまだありません」 | 表のまま横にスクロール（U-4。ベースの `table-scroll`・`data-table`） | L-4、L-5、F-5、U-2、U-4、U-13、B-7、LY-5、LY-6 |
| `app/views/admin/daily_menus/new.html.erb` | 一覧へ戻るリンク「‹ 日別献立の一覧へ」（`.admin-back`）、見出し「日別献立の登録」、フォーム | なし | なし | LY-5 |
| `app/views/admin/daily_menus/edit.html.erb` | 一覧へ戻るリンク「‹ 日別献立の一覧へ」（`.admin-back`）、見出し「日別献立の編集」、フォーム | なし | なし | LY-5 |
| `app/views/admin/daily_menus/_form.html.erb` | 提供日、弁当（選択肢は `selectable_bentos`。文字は「弁当名（弁当タイプ）」、非販売は「弁当名（弁当タイプ・非販売）」。先頭に「選択してください」。欄の下に「同じ提供日に、同じ弁当タイプの献立は1件まで登録できます」（`.field-hint`））、提供数上限、送信ボタン「保存する」 | エラーは各項目の下。文言は 既定と、3 の表の文言 | ラベルは欄の上、欄は幅 100%（U-6） | F-1、F-3、U-2、U-6、V-5 |

デザイン（見た目と「？」の文言の元。出すものは上の表が決め、表に無い要素は作らずに止まる。クラス名の読み替えは `docs/base.md` の 8-2）：`docs/design/admin-menus.dc.html`、`docs/design/admin-menu-form.dc.html`、`docs/design/admin-m-menus.dc.html`、`docs/design/admin-m-menu-form.dc.html`

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| model | `spec/models/daily_menu_spec.rb` | 異常値 | 同じ提供日に、別の弁当タイプの献立は保存でき、同じ弁当タイプの別の弁当の献立は保存できないこと |
| model | `spec/models/daily_menu_spec.rb` | 正常 | 別の提供日なら、同じ弁当タイプの献立を保存できること |
| model | `spec/models/daily_menu_spec.rb` | 正常 | 登録済みの献立を、弁当を変えずに更新できること（自分自身と重複と判定しない） |
| model | `spec/models/daily_menu_spec.rb` | 正常 | 登録済みの献立を、同じ弁当タイプの別の弁当に変えて更新できること（変更前の自分自身と重複と判定しない） |
| model | `spec/models/daily_menu_spec.rb` | 異常値 | 非販売の弁当の献立は保存できないこと |
| model | `spec/models/daily_menu_spec.rb` | 正常 | 登録したあとで弁当が非販売になっても、提供数上限を更新できること |
| model | `spec/models/daily_menu_spec.rb` | 正常 | `selectable_bentos` は、販売中の弁当と今の弁当だけを、表示順で返すこと |
| system | `spec/system/admin/daily_menus_spec.rb` | 正常 | 提供日・弁当・提供数上限を入れて登録すると、一覧に入力した値が出て、「献立を登録しました」が出ること |
| system | `spec/system/admin/daily_menus_spec.rb` | 正常 | 提供数上限を編集すると、一覧に変更後の値が出ること |
| system | `spec/system/admin/daily_menus_spec.rb` | 正常 | 注文が無い献立を削除すると、一覧から消え、ほかの献立は残ること |
| system | `spec/system/admin/daily_menus_spec.rb` | 異常値 | 同じ提供日に同じ弁当タイプの献立を登録すると、登録されず、「弁当と同じ弁当タイプの献立が、この提供日に登録済みです」が出ること |
| system | `spec/system/admin/daily_menus_spec.rb` | 異常値 | キャンセル済みの注文だけがある献立も、削除されず、「注文が存在しているので削除できません」が出ること |
| system | `spec/system/admin/daily_menus_spec.rb` | 権限 | ログインせずに一覧を開くと、管理者のログイン画面（`/admin/session/new`）に移り、「ログインしてください」が出ること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/admin/daily_menus_controller.rb` | 新規 |
| `app/views/admin/daily_menus/`（index・new・edit・_form） | 新規 |
| `app/models/daily_menu.rb` | 変更 |
| `config/locales/ja.yml` | 変更（`daily_menu` のエラーの文言と、`activerecord.attributes.daily_menu.orders`「注文」を足す。削除できないときの文言に使う） |
| `spec/models/daily_menu_spec.rb` | 新規（先に `menus` が入っていれば変更） |
| `spec/system/admin/daily_menus_spec.rb` | 新規 |
| `spec/system/admin/orders_spec.rb` | 変更（main に取り込むとき。同じ日に和食の献立を2つ作っていた準備データの、片方を洋食にする） |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| admin_login | 管理者のログイン |
| admin_bentos | `Bento` に書く、弁当タイプの enum |
