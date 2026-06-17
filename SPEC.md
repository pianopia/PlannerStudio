# PlannerStudio 仕様書

## 概要

PlannerStudio は、Nim + Crown + Tiara + NimtraORM + TursoDB で構築する **RPG 向けゲームプランニング・データ設計ツール** です。企画・レベルデザイン・データ設計を Web UI 上で行い、Unity 向け CSV としてエクスポート／インポートできます。

## 技術スタック

| レイヤ | 技術 |
|--------|------|
| 言語 | Nim 2.2+ |
| Web フレームワーク | Crown（Basolato + HTMX、ファイルシステムルーティング） |
| UI コンポーネント | Tiara |
| ORM / DB | NimtraORM → TursoDB（libSQL） |
| エクスポート形式 | Unity 互換 CSV |

## 目的

RPG 開発において、以下を **単一のプロジェクト** として一元管理する。

- フラグ（クエスト進行・イベント状態）
- アイテム定義とドロップテーブル
- 動的パラメータ（HP, MP, 攻撃力など拡張可能なステータス）
- ステージ／レベルデザイン
- ステージ解放条件・ギミック
- 音源データとマップ上配置
- NPC 会話・選択肢
- マップ上エンティティ配置
- コンセプトアート参照
- Unity 向け CSV 入出力

## 機能要件

### 1. プロジェクト管理

- 複数ゲームプロジェクトを作成・切替
- 各データは `project_id` でスコープ分離

### 2. フラグ管理 (`/flags`)

- フラグキー、表示名、説明
- 型: `bool` / `int` / `string`
- デフォルト値
- 用途メモ（クエスト ID、イベント ID など）

### 3. アイテム管理 (`/items`)

- アイテムキー、名称、説明テキスト
- アイテム種別（消耗品、装備、キーアイテム等）
- 効果値（JSON: `{ "hp": 50, "attack": 10 }` など動的キー）
- アイコン／スプライト参照パス

### 4. アイテムドロップ管理 (`/drops`)

- ドロップ元（敵 ID / 宝箱 ID / イベント ID）
- ドロップアイテム、確率、最小／最大個数
- 条件式 JSON（フラグ・ステージ・パラメータ条件）

### 5. 動的パラメータ (`/parameters`)

- ランタイムで増やせるステータス定義
- キー、表示名、型（int / float / string / bool）
- デフォルト値、最小／最大、表示順
- カテゴリ（プレイヤー、敵、装備補正など）

### 6. ステージ／レベルデザイン (`/stages`)

- ステージキー、名称、説明
- 解放条件 JSON（必要フラグ、必要ステージ、必要アイテム等）
- 表示順、難易度、推奨レベル
- 関連マップ ID

### 7. ギミック登録 (`/gimmicks`)

- 所属ステージ
- ギミックキー、名称、種別（スイッチ、扉、トラップ等）
- 設定 JSON（トリガー、効果、連動フラグ）
- 発動条件 JSON

### 8. 音源管理 (`/audio`)

- 音源キー、名称、ファイルパス
- 種別（BGM / SE / Voice）
- デフォルト音量、ループ設定
- **配置**: ステージ上の座標 (x, y, z)、トリガー条件

### 9. NPC 会話 (`/dialogues`)

- NPC ID、会話キー、話者名、本文
- 表示順、前提フラグ条件
- **選択肢**: テキスト、遷移先会話キー、フラグ変更 JSON、ソート順

### 10. マップ配置 (`/maps`)

- ステージ紐付け
- エンティティ種別（NPC / アイテム / イベント / ギミック / スポーン等）
- エンティティキー、座標 (x, y, z)、回転
- メタデータ JSON

### 11. コンセプトアート (`/concept-art`)

- タイトル、ファイルパス、説明、タグ
- 関連ステージ（任意）
- サムネイル表示用パス

### 12. Unity CSV エクスポート／インポート (`/export`)

#### エクスポート

- エンティティ種別ごとに CSV 生成
- 列マッピング設定（DB カラム → Unity CSV ヘッダー）
- 一括 ZIP または個別ダウンロード
- UTF-8 BOM 付き（Excel 互換）

#### デフォルト CSV ファイル名

| エンティティ | ファイル名 |
|-------------|-----------|
| フラグ | `Flags.csv` |
| アイテム | `Items.csv` |
| ドロップ | `ItemDrops.csv` |
| パラメータ | `Parameters.csv` |
| ステージ | `Stages.csv` |
| ギミック | `Gimmicks.csv` |
| 音源 | `AudioAssets.csv` |
| 音源配置 | `AudioPlacements.csv` |
| 会話 | `Dialogues.csv` |
| 選択肢 | `DialogueChoices.csv` |
| マップ配置 | `MapEntities.csv` |
| コンセプトアート | `ConceptArt.csv` |

#### インポート

- CSV アップロード（multipart）
- 既存データの upsert（キー衝突時は更新）
- インポート結果サマリー（追加 / 更新 / スキップ件数）

## 非機能要件

- SSR + HTMX による部分更新（Tiara コンポーネント）
- TursoDB 接続: `TURSO_DATABASE_URL` / `TURSO_AUTH_TOKEN`
- httpbeast マルチスレッド対応: Nimtra `initLibSQLSyncThreadPool`
- 日本語 UI

## ディレクトリ構成

```
PlannerStudio/
├── SPEC.md                 # 本仕様書
├── plannerstudio.nimble
├── crown.json
├── .env.example
├── db/migrations/          # SQL マイグレーション（nimtra CLI）
├── src/
│   ├── lib/
│   │   ├── models.nim      # Nimtra モデル定義
│   │   ├── db.nim          # DB 接続・ヘルパー
│   │   ├── migrate.nim     # 起動時マイグレーション
│   │   ├── ui.nim          # Tiara 管理画面シェル
│   │   └── csv_io.nim      # Unity CSV 入出力
│   └── app/
│       ├── layout/layout.nim
│       ├── page.nim        # ダッシュボード
│       ├── flags/page.nim
│       ├── items/page.nim
│       ├── drops/page.nim
│       ├── parameters/page.nim
│       ├── stages/page.nim
│       ├── gimmicks/page.nim
│       ├── audio/page.nim
│       ├── dialogues/page.nim
│       ├── maps/page.nim
│       ├── concept-art/page.nim
│       └── export/page.nim
└── public/                 # 静的アセット
```

## 将来拡張（スコープ外・記録のみ）

- ユーザー認証・権限管理
- 変更履歴・差分ビュー
- ビジュアルマップエディタ（キャンバス上ドラッグ配置）
- Unity ScriptableObject 直接エクスポート
- 協業用リアルタイム同期

## 変更履歴

| 日付 | 内容 |
|------|------|
| 2026-06-16 | 初版作成 |
