# 構築手順書（PoC）

## 1. 前提
- Azureサブスクリプション
- Azure CLI / Bicep
- SharePointサイト管理者権限
- Entra IDアプリ登録権限

## 2. 構築ステップ
### Step 1: リソース作成（IaC）
```bash
cd /tmp/workspace/yuyalush/display-anauncement/iac
cp params/dev.parameters.json params/local.parameters.json
# local.parameters.jsonの値を環境に合わせて修正
./scripts/deploy.sh <resource-group> <location> params/local.parameters.json
```

### Step 2: SharePoint連携設定
1. Logic AppsのSharePointコネクタを有効化
2. 監視対象ライブラリ（WAV保存先）を指定
3. WAV追加イベント時にワークフロー起動を確認

### Step 3: 音声・要約設定
1. Azure AI Speechの認証情報をKey Vaultへ格納
2. Azure OpenAIデプロイ（例: `gpt-4o-mini`）を作成
3. Logic Apps / Functionsの環境変数へ参照設定

### Step 4: データストア初期化
- Cosmos DBに以下コンテナ作成（IaC実施済）
  - announcements
  - dictionaries
  - processingLogs

### Step 5: アプリ公開
1. Static Web Appsへフロントエンド配備
2. Functions APIを接続
3. 一覧/詳細/修正/辞書API疎通確認

## 3. 動作確認（PoC受入）
1. SharePointへWAVを投入
2. タイトルが一覧に表示されること
3. 詳細で原文を確認できること
4. 原文修正が保存されること
5. 辞書追加後の新規音声で誤植改善が反映されること

## 4. 運用（PoC期間）
- 誤植発見時は辞書へ登録
- 失敗時はprocessingLogsを確認
- 監視はApplication Insightsの失敗率と実行時間を確認
