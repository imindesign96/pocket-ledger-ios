# PocketLedger

[![CI](https://github.com/imindesign96/pocket-ledger-ios/actions/workflows/ci.yml/badge.svg)](https://github.com/imindesign96/pocket-ledger-ios/actions/workflows/ci.yml)

![iOS Simulatorで動作するPocketLedgerのダッシュボード](docs/images/pocket-ledger-dashboard.png)

PocketLedgerは、日々の支出を素早く記録し、オフライン環境でも安心して使える家計管理アプリです。単なる画面サンプルではなく、データ同期、レシートOCR、認証、課金、Widget、Live Activities、テスト、CI/CDまで含め、実務に近い構成を学ぶために開発しています。

このリポジトリで伝えたいのは、完成した機能の数だけではありません。小さな単位で実装・検証し、失敗から原因を調べ、改善を積み重ねる姿勢をコミット履歴に残しています。

## このプロジェクトで取り組んだ課題

- Presentation–Domain–Dataによる責務と依存方向の分離
- 金額を浮動小数点ではなく最小通貨単位の整数で扱う設計
- SwiftDataを即時のデータソースとするオフラインファースト構成
- オフライン更新を保持するmutation queueと、バージョン付きAPIへの同期
- cursor pagination、idempotency、optimistic concurrencyを考慮した同期API
- VisionKitによる書類撮影と、日本語・英語・ベトナム語のVision OCR
- OCR結果をそのまま保存せず、信頼度を考慮してユーザーが確認できるフロー
- Keychainによる認証情報管理とLocalAuthenticationによるアプリロック
- StoreKit 2による購入、復元、entitlement検証、transaction監視
- App Groupを利用したWidgetとActivityKitによる買い物予算の表示
- App Intentからも同じRepositoryを利用するクイック入力
- Swift Chartsによるカテゴリ別支出の可視化
- GitHub Actions、Bitrise、fastlaneによる検証とTestFlight配布の自動化

## アーキテクチャ

アプリはPresentation–Domain–Dataの境界を持ち、Domain層がSwiftUI、SwiftData、ネットワークなどの実装詳細へ依存しないようにしています。

```mermaid
flowchart LR
    UI["Presentation / SwiftUI"] --> UC["Domain / Use Cases"]
    UC --> RP["Domain / Repository Protocols"]
    DATA["Data / SwiftData・API"] --> RP
    DATA --> QUEUE["Offline Mutation Queue"]
    QUEUE --> API["Versioned Mock API"]
```

SwiftDataをローカルのsource of truthとし、変更はmutation queueへ保存してからサーバーと同期します。通信失敗時にも入力を失わず、再送時にはidempotency keyによって重複更新を防ぎます。

詳細は[アーキテクチャ資料](docs/architecture.md)および[ADR](docs/adr)に記録しています。

## テスト戦略

- Unit Test：金額計算、レシート解析、Repositoryの置換動作
- Integration Test：in-memory SwiftDataへの保存・削除と同期キュー
- Backend Contract Test：認証、pagination、idempotent mutation
- E2E Test：手入力、OCR結果の確認、買い物セッションの3つの重要フロー

UIテストは`--ui-testing`で決定的なデータを使います。CIではUnit/Integration TestとUI Testを別のXCTest sessionで実行し、テスト間に残ったアプリprocessが次のUIテストへ影響しないようにしています。この分離も、実際にCI固有の失敗を調査して改善した結果です。

## 実行方法

```bash
brew install xcodegen
xcodegen generate
open PocketLedger.xcworkspace
```

`PocketLedger` schemeとiPhone Simulatorを選択してください。同期機能を確認する場合は、先にmock backendを起動します。

```bash
npm --prefix backend start
```

Simulatorでは`http://127.0.0.1:8090`、`demo-access-token`、`demo-refresh-token`を使用します。VisionKitのdocument cameraは実機が必要なため、Simulatorでは再現可能なサンプルレシートを用意しています。

## テスト方法

```bash
npm --prefix backend test
./scripts/run_ios_tests.sh
```

## 学習と継続的な改善

このプロジェクトでは、コードを書くことだけでなく「なぜその設計にしたか」「失敗をどう切り分けたか」を説明できる状態を目指しています。

- 実装を小さなcheckpointに分け、各コミットの目的を明確にする
- Domain logic、永続化、ユーザー操作を異なるtest levelで検証する
- localでは成功しCIだけ失敗するケースも、`.xcresult`とprocess lifecycleから原因を追う
- ADRに設計判断とtrade-offを残し、後から変更理由を説明できるようにする
- 未実装や制約を隠さず、次に改善する項目として明示する

今後は競合解決UI、background retry、完全なlocalization、production向けtoken rotationを追加し、アクセシビリティとperformance計測も強化する予定です。

## 現在の制約

backendはAPI contractを検証するためのin-memory simulatorであり、実際の金融サービスではありません。StoreKitとTestFlightの実配布には、開発者本人が管理するApp Store Connect設定、証明書、署名情報が必要です。

実装背景をまとめたベトナム語の記事は[こちら](docs/technical-article-vi.md)です。
