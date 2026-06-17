# PlannerStudio

RPG 向けゲームプランニング・データ設計ツール。Nim + Crown + Tiara + NimtraORM + TursoDB で構築されています。

詳細な機能要件は [SPEC.md](./SPEC.md) を参照してください。

## 機能

- フラグ管理
- アイテム定義・ドロップテーブル
- 動的パラメータ
- ステージ / レベルデザイン
- ギミック登録
- 音源データとマップ配置
- NPC 会話・選択肢
- マップ上エンティティ配置
- コンセプトアート参照
- Unity 向け CSV エクスポート / インポート

## セットアップ

### 1. 依存関係

```bash
nimble install -y
```

### 2. 環境変数

```bash
cp .env.example .env
```

`.env` を編集:

- `SECRET_KEY` — Basolato 用（ランダムな長い文字列）
- `TURSO_DATABASE_URL` — TursoDB の libSQL URL
- `TURSO_AUTH_TOKEN` — Turso 認証トークン

### 3. マイグレーション

```bash
nimble migrate
```

### 4. 開発サーバー

```bash
crown dev
```

http://localhost:8080/ でダッシュボードが開きます。

## 本番ビルド

```bash
SECRET_KEY=your-secret PORT=8080 crown build
.crown/main
```

## 技術スタック

| コンポーネント | パッケージ |
|---------------|-----------|
| Web フレームワーク | [Crown](https://github.com/nimmer-jp/crown) |
| UI | [Tiara](https://github.com/nimmer-jp/tiara) |
| ORM | [Nimtra](https://github.com/nimmer-jp/nimtra) |
| データベース | [TursoDB](https://turso.tech/) |

## ディレクトリ

```
src/
  lib/          # モデル、DB、CSV、UI ヘルパー
  app/          # Crown ページ（ファイルシステムルーティング）
SPEC.md         # 仕様書
```
