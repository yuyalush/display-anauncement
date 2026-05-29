# サービスアーキテクチャ設計（PoC）

## 1. 設計方針
- Azureのマネージドサービスを優先
- 取り込み〜掲載を自動化
- 誤植低減は辞書メンテで継続改善

## 2. 採用サービス（PoC）
- **Azure Logic Apps**: SharePointトリガーと全体オーケストレーション
- **Azure Blob Storage**: WAV原本保管
- **Azure AI Speech**: 文字起こし
- **Azure OpenAI Service**: タイトル要約生成
- **Azure Cosmos DB (SQL API)**: アナウンス・辞書・処理状態データ
- **Azure Functions**: API（一覧/詳細/修正/辞書管理）
- **Azure Static Web Apps**: 画面ホスティング
- **Azure Key Vault**: 接続情報・キー管理
- **Application Insights**: 監視

## 3. データモデル（最小）
### 3.1 announcements
- `id`: WAVファイル名（ユニーク）
- `createdAt`
- `department`
- `title`
- `transcriptRaw`
- `transcriptEdited`
- `status`（transcribed/summarized/published/error）

### 3.2 dictionaries
- `id`
- `term`
- `reading`
- `replacement`
- `enabled`
- `createdBy`
- `updatedAt`

### 3.3 processingLogs
- `id`
- `announcementId`
- `step`
- `result`
- `message`
- `timestamp`

## 4. 処理シーケンス
1. SharePointにWAV追加
2. Logic Appsがイベント検知
3. WAVをBlobへコピー
4. 辞書を取得してSpeechに反映し文字起こし
5. OpenAIでタイトルを生成
6. Cosmos DBへ保存
7. Web画面に時系列表示
8. 必要時、原文修正/辞書追加

## 5. M365連携の代替（将来検討）
- SharePointトリガーをPower Automate主体に切替
- 原文修正UIをPower Apps化
- Teams通知をPower Automateで追加

> 本PoCはAzure中心で構築し、上記は運用最適化の代替案として記録する。

## 6. 図
- 全体フロー: `docs/diagrams/overall-flow.mmd`
- 論理アーキテクチャ: `docs/diagrams/logical-architecture.mmd`
