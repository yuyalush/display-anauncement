# IaC（PoC）

## 構成
- `main.bicep`: PoC向けAzure基盤（Storage, Speech, OpenAI, Cosmos DB, Functions, SWA, Logic Appsなど）
- `params/dev.parameters.json`: 開発環境用パラメータ
- `scripts/deploy.sh`: デプロイスクリプト

## デプロイ
```bash
cd /tmp/workspace/yuyalush/display-anauncement/iac
./scripts/deploy.sh <resource-group> <location> params/dev.parameters.json
```

## デプロイ後に実施する設定
- Logic AppsのSharePointトリガー接続設定
- OpenAIモデル実デプロイ（`openAiDeploymentName`に合わせる）
- Key Vaultへのシークレット登録とFunctions/Logic Appsの参照設定
- Static Web Appsへのフロントエンド配置
