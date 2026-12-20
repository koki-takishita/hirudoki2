# 管理：配達エリアの管理（admin_delivery_areas）

- 仕様書の節：2-2、3-7、4（配達エリア）
- 状態：実装済み（2026/12/20）

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes


| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /admin/delivery_areas` | `Admin::DeliveryAreasController#index` | 管理者 | B-1 |
| `GET /admin/delivery_areas/new` | `Admin::DeliveryAreasController#new` | 管理者 | B-1 |
| `POST /admin/delivery_areas` | `Admin::DeliveryAreasController#create` | 管理者 | B-1 |
| `GET /admin/delivery_areas/:id/edit` | `Admin::DeliveryAreasController#edit` | 管理者 | B-1 |
| `PATCH /admin/delivery_areas/:id` | `Admin::DeliveryAreasController#update` | 管理者 | B-1 |
| `DELETE /admin/delivery_areas/:id` | `Admin::DeliveryAreasController#destroy` | 管理者 | B-1 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
namespace :admin do
  resources :delivery_areas, only: %i[index new create edit update destroy]
end
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/admin/delivery_areas_controller.rb` | index | `DeliveryArea` を出す（有効も無効も）。並び順は郵便番号の順（`order(:postal_code)`）。ページ送りは 20件（L-4） | L-1 |
| `app/controllers/admin/delivery_areas_controller.rb` | new | 空の `DeliveryArea` を作り、フォームを出す | F-1 |
| `app/controllers/admin/delivery_areas_controller.rb` | create | 保存する。成功：一覧へ、flash は「配達エリアを登録しました」。失敗：new を 422 で描く | F-2、FL-1、FL-2 |
| `app/controllers/admin/delivery_areas_controller.rb` | edit | `DeliveryArea.find` | F-1、B-4 |
| `app/controllers/admin/delivery_areas_controller.rb` | update | 更新する。成功：一覧へ、flash は「配達エリアを更新しました」。失敗：edit を 422 で描く | F-2、FL-1、FL-2 |
| `app/controllers/admin/delivery_areas_controller.rb` | destroy | 削除する。成功：一覧へ、flash は「配達エリアを削除しました」。注文または定期注文設定から参照されていて削除できないとき：一覧へ、alert はモデルのエラー（文言は Rails の既定。「注文が存在しているので削除できません」「定期注文設定が存在しているので削除できません」） | F-6、FL-1、FL-3 |

受け取るパラメータ（`params.expect` に書くもの）：`delivery_area: %i[name postal_code active]`

## 3. model

### カラム

| モデル（テーブル） | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| `DeliveryArea`（`delivery_areas`） | `docs/schema.md` の「配達エリア」のとおり | 同左 | 同左 | 同左 | 同左 |

### バリデーション

| モデル | 項目 | ルール（必須・長さ・範囲・形式・一意） | エラーメッセージ | パターン |
|---|---|---|---|---|
| `DeliveryArea` | `name` | 必須。前後の空白を除く。最大 50文字 | 既定 | V-1、V-4 |
| `DeliveryArea` | `postal_code` | 必須。一意。前後の空白を除く。半角数字7桁だけ（`format: { with: /\A\d{7}\z/ }`）。ハイフン入り・全角はエラー | 既定 | V-1、V-4 |

### 関連

| モデル | 関連（`belongs_to`・`has_many` と `dependent:`） |
|---|---|
| `DeliveryArea` | `has_many :orders, dependent: :restrict_with_error`（注文から参照されている配達エリアは削除できない） |
| `DeliveryArea` | `has_many :subscriptions, dependent: :restrict_with_error`（定期注文設定から参照されている配達エリアは削除できない） |

### scope・メソッド

| モデル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|
| `DeliveryArea` | `active` | なし | `active` が true の配達エリア。並び順は付けない（使う側で付ける） | L-2 |

### テーブルのない普通のクラス（M-10）・ヘルパー（U-9）

作るものだけ書く。無ければ「なし」。ここにないクラス・ヘルパーは作らない。

| 種類（クラス ／ ヘルパー） | ファイル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|---|
| なし | なし | なし | なし | なし | なし |

## 4. views

仕様書にないものは作らない。画面ごとに、出すものを上から順に書く。

| 画面（ファイル） | 出すもの（項目・ボタン・リンク・文言。上から順） | 空のとき・エラーのときの表示 | SP 幅での形 | パターン |
|---|---|---|---|---|
| `app/views/admin/delivery_areas/index.html.erb` | 見出し「配達エリア」、その右に登録画面へのリンク「＋ 配達エリアを登録する」（`button-compact button-compact-primary`）、配達エリアの表（列は「エリア名」（編集へのリンク）、「郵便番号」（保存したままの7桁）、「有効フラグ」（「有効」「無効」のバッジ。文言は view に直接書く。ヘルパーは作らない）、「操作」（削除ボタン「削除」（`link-danger`）。確認の文言は「「（エリア名）」を削除します。よろしいですか？」））、ページ送り。各行の「編集」リンクは作らない | 0件：「配達エリアはまだありません」 | 表のまま。表の中だけ横にスクロールする（U-4） | L-5、F-5、U-2、U-4、U-5、U-7、U-13、LY-5、LY-6 |
| `app/views/admin/delivery_areas/new.html.erb` | 一覧へ戻るリンク「‹ 配達エリアの一覧へ」（`admin-back`）、見出し「配達エリアの登録」、フォーム | なし | なし | LY-5 |
| `app/views/admin/delivery_areas/edit.html.erb` | 一覧へ戻るリンク「‹ 配達エリアの一覧へ」（`admin-back`）、見出し「配達エリアの編集」、フォーム | なし | なし | LY-5 |
| `app/views/admin/delivery_areas/_form.html.erb` | エリア名、郵便番号（欄の下に案内「7桁の数字を、ハイフンなしで入力してください」）、有効フラグ（ラベルは「有効フラグ」。ラジオボタン：有効／無効。欄の下に案内「無効のエリアは、利用者の配達エリアの選択肢に表示されません」）、送信ボタン「保存する」 | エラーは各項目の下。文言は 既定 | ラベルは欄の上、欄は幅 100%（U-6） | F-1、F-3、U-2、U-6、V-5 |

デザイン（見た目と「？」の文言の元。出すものは上の表が決め、表に無い要素は作らずに止まる。クラス名の読み替えは `docs/base.md` の 8-2）：`docs/design/admin-areas.dc.html`、`docs/design/admin-area-form.dc.html`、`docs/design/admin-m-areas.dc.html`、`docs/design/admin-m-area-form.dc.html`

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| model | `spec/models/delivery_area_spec.rb` | 正常 | 有効な配達エリアだけを返す scope は、有効な配達エリアを返し、無効な配達エリアを返さないこと |
| system | `spec/system/admin/delivery_areas_spec.rb` | 正常 | エリア名と郵便番号を入れて登録すると、一覧に入力した値が出て、「配達エリアを登録しました」が出ること |
| system | `spec/system/admin/delivery_areas_spec.rb` | 正常 | 配達エリアを編集すると、一覧に変更後の値が出ること |
| system | `spec/system/admin/delivery_areas_spec.rb` | 正常 | 有効な配達エリアを無効に切り替えられること（編集画面のラジオボタン） |
| system | `spec/system/admin/delivery_areas_spec.rb` | 正常 | 参照されていない配達エリアを削除すると、一覧から消え、ほかの配達エリアは残ること |
| system | `spec/system/admin/delivery_areas_spec.rb` | 異常値 | 注文から参照されている配達エリアを削除しようとすると、削除されず、「注文が存在しているので削除できません」が出ること |
| system | `spec/system/admin/delivery_areas_spec.rb` | 異常値 | 定期注文設定から参照されている配達エリアを削除しようとすると、削除されず、「定期注文設定が存在しているので削除できません」が出ること |
| system | `spec/system/admin/delivery_areas_spec.rb` | 権限 | ログインせずに一覧を開くと、管理者のログイン画面（`/admin/session/new`）に移り、「ログインしてください」が出ること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/admin/delivery_areas_controller.rb` | 新規 |
| `app/views/admin/delivery_areas/`（index・new・edit・_form） | 新規 |
| `app/models/delivery_area.rb` | 変更 |
| `config/locales/ja.yml`（`activerecord.attributes.delivery_area` に `orders`・`subscriptions` の表示名を足す） | 変更 |
| `spec/models/delivery_area_spec.rb` | 新規 |
| `spec/system/admin/delivery_areas_spec.rb` | 新規 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| admin_login | 管理者のログイン |
