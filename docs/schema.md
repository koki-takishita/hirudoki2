# テーブル定義

- 状態：下書き（AI の案。人が直す）

仕様書「4. データベース設計」の写し。型・NULL・既定値・制約は仕様書のとおり。英語名（テーブル名・カラム名・enum の値・名前空間）だけが AI の案。仕様書の定義に無いものは表に書かず、末尾の「仕様書から決まらないこと」で判断を仰ぐ。
すべてのテーブルに `created_at`・`updated_at`（datetime、NULL 不可）を持つ。

## 役割と名前空間

| 役割（仕様書の言葉） | モデル | 名前空間（URL の先頭・モジュール） |
|---|---|---|
| 利用者 | `User` | なし |
| 管理者 | `Admin` | `/admin`、`Admin::` |

## 利用者（users）

| 仕様書の項目 | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| 氏名 | `name` | string | 不可 | なし | なし |
| メールアドレス | `email` | string | 不可 | なし | 一意 |
| パスワード（ハッシュ化して保存） | `password_digest` | string | 不可 | なし | なし |
| 電話番号 | `phone_number` | string | 不可 | なし | なし |

## 管理者（admins）

| 仕様書の項目 | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| 氏名 | `name` | string | 不可 | なし | なし |
| メールアドレス | `email` | string | 不可 | なし | 一意 |
| パスワード（ハッシュ化して保存） | `password_digest` | string | 不可 | なし | なし |

## 弁当（bentos）

| 仕様書の項目 | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| 弁当名 | `name` | string | 不可 | なし | なし |
| 説明 | `description` | text | 可 | なし | なし |
| 弁当タイプ | `bento_type` | string | 不可 | なし | なし |
| 価格（税抜・1個あたり） | `price` | integer | 不可 | なし | check（0以上） |
| 販売フラグ | `on_sale` | boolean | 不可 | true | なし |
| 表示順 | `display_order` | integer | 不可 | なし | なし |
| 画像（1枚） | カラムなし（Active Storage の添付 `image`） | なし | なし | なし | なし |

- enum の値（仕様書の言葉 → DB に入れる値）：和食 → `japanese`、洋食 → `western`、中華 → `chinese`、ヘルシー → `healthy`

## 配達エリア（delivery_areas）

| 仕様書の項目 | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| エリア名 | `name` | string | 不可 | なし | なし |
| 郵便番号（7桁） | `postal_code` | string | 不可 | なし | 一意 |
| 有効フラグ | `active` | boolean | 不可 | true | なし |

## 日別献立（daily_menus）

| 仕様書の項目 | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| 提供日 | `served_on` | date | 不可 | なし | なし |
| 弁当 | `bento_id` | 参照 | 不可 | なし | 外部キー |
| 提供数上限 | `capacity` | integer | 不可 | なし | check（0以上） |

- 複数カラムの一意制約：（`served_on`, `bento_id`）
- 残数を持つカラムは作らない（注文から算出する）

## 注文（orders）

| 仕様書の項目 | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| 利用者 | `user_id` | 参照 | 不可 | なし | 外部キー |
| 日別献立 | `daily_menu_id` | 参照 | 不可 | なし | 外部キー |
| 個数 | `quantity` | integer | 不可 | なし | check（1〜3） |
| 配達エリア | `delivery_area_id` | 参照 | 不可 | なし | 外部キー |
| 配達先住所 | `delivery_address` | string | 不可 | なし | なし |
| 単価（注文時点の税抜価格の控え） | `unit_price` | integer | 不可 | なし | なし |
| 割引単価（注文時点の1個あたり割引額の控え） | `unit_discount` | integer | 不可 | なし | なし |
| 合計金額（税込） | `total_price` | integer | 不可 | なし | なし |
| ステータス | `status` | string | 不可 | `ordered` | なし |
| 生成元の定期注文設定（手動注文は NULL） | `subscription_id` | 参照 | 可 | なし | 外部キー |

- enum の値（仕様書の言葉 → DB に入れる値）：注文済 → `ordered`、受取済 → `received`、キャンセル済 → `canceled`

## 定期注文設定（subscriptions）

| 仕様書の項目 | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| 利用者 | `user_id` | 参照 | 不可 | なし | 外部キー |
| 曜日（月〜金のみ） | `day_of_week` | integer | 不可 | なし | なし |
| 弁当タイプ | `bento_type` | string | 不可 | なし | なし |
| 個数 | `quantity` | integer | 不可 | なし | check（1〜3） |
| 配達エリア | `delivery_area_id` | 参照 | 不可 | なし | 外部キー |
| 配達先住所 | `delivery_address` | string | 不可 | なし | なし |
| 有効フラグ | `active` | boolean | 不可 | true | なし |

- 複数カラムの一意制約：（`user_id`, `day_of_week`）
- enum の値（仕様書の言葉 → DB に入れる値）：弁当タイプは弁当と同じ。曜日は 月 → 1、火 → 2、水 → 3、木 → 4、金 → 5（Ruby の `Date#wday` と同じ数）

## 評価（reviews）

| 仕様書の項目 | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| 注文 | `order_id` | 参照 | 不可 | なし | 外部キー。一意 |
| 評価 | `rating` | integer | 不可 | なし | check（1〜5） |
| コメント | `comment` | text | 可 | なし | なし |

## 仕様書から決まらないこと

| # | テーブル・項目 | 決まっていないこと |
|---|---|---|
| S1 | 日別献立 | 「同じ提供日に、同じ弁当タイプの献立を2件以上登録できない」を、DB の一意制約で表すか、アプリケーション側の検証で表すか（仕様書は「自由に判断してよい」）。DB で表す場合は、足すカラム・制約 |
| S2 | 「参照」の項目すべて（`bento_id`・`user_id`・`daily_menu_id`・`delivery_area_id`・`subscription_id`・`order_id`） | 仕様書の型は「参照」で、制約欄に外部キーの記載は無い。表には「外部キー」と書いた（パターン B-5 の `foreign_key: true`）。外部キー制約を付けるか |
