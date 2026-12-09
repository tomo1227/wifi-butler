# WiFi Butler

macOS メニューバーアプリです。パスワード不要な Wi-Fi への再接続と、Captive Portal の手動認証を補助します。元々は飲食店・列車・駅・空港のフリー Wi-Fi を対象としていましたが、現在は一般的な Wi-Fi も含めて監視・再接続できます。通信障害と Captive Portal の候補を区別し、確認した URL を選んだブラウザで開けます。利用規約への同意やログイン操作はアプリから行いません。

| 監視対象 | SSID |
| --- | --- |
| ドトール | `DOUTOR_FREE_Wi-Fi` |
| サンマルクカフェ | `309cafe_Wi-Fi` |
| [スターバックス](https://starbucks.wi2.co.jp/sp/sma_index_jp.html?locale=jp) | `at_STARBUCKS_Wi2` |
| [タリーズコーヒー](https://www.tullys.co.jp/wifi/) | `tullys_Wi-Fi` |
| [マクドナルド](https://www.mcdonalds.co.jp/shop/mcdwifi/) | `00_MCD-FREE-WIFI` |
| 東海道・山陽・九州新幹線の車内 | `Shinkansen_Free_Wi-Fi` |
| [JR東日本の対象車両](https://jreastfaq.jreast.co.jp/faq/show/2968)・[一部の駅](https://www.gotokyo.org/en/plan/wifi-connectivity/wifi_hotspotguide.html) | `JR-EAST_FREE_Wi-Fi` |
| [東海道新幹線の駅構内など](https://railway.jr-central.co.jp/wireless/free_wifi.html) | `JR-Central_FREE` |
| [羽田空港](https://tokyo-haneda.com/service/facilities/wireless_lan.html) | `HANEDA-FREE-WIFI` |
| [成田空港](https://www.narita-airport.jp/ja/service/internet/power-outlet/) | `FreeWiFi-NARITA` |

表はよく使われるフリー Wi-Fi の例です。一覧にない Wi-Fi やパスワード付きの Wi-Fi でも監視できます。再接続はパスワード不要なオープンネットワークに限ります。各サービスでの実地認証は未検証です。

## ビルド・実行

Swift 6.4 以降を含む Xcode と、macOS 15 以降が必要です。外部ライブラリは不要です。

```sh
make test   # XCTest（実際の Wi-Fi やブラウザ操作に依存しません）
make build  # .build/WiFiButler.app を作成・署名
make run    # アプリをビルドして起動
make lint   # swift-format のルールを確認
```

ローカルビルドは既定でアドホック署名です。継続して位置情報権限を使う場合は、安定したコード署名 ID を `make build SIGN_IDENTITY="…"` で指定してください。署名し直した際に macOS が権限を再確認することがあります。

### Mac App Store 外での配布

Apple Developer Program の **Developer ID Application** 証明書と秘密鍵をキーチェーンに用意します。署名 ID は `security find-identity -v -p codesigning` で確認できます。

```sh
xcrun notarytool store-credentials wifi-butler-notary \
  --apple-id "<Apple Account>" --team-id "<Team ID>"
make notarize SIGN_IDENTITY="Developer ID Application: <名前> (<Team ID>)" \
  NOTARY_PROFILE=wifi-butler-notary
```

`store-credentials` がパスワードを求めたら、Apple Account のアプリ用パスワードを入力します。`make notarize` はリリースビルドを Hardened Runtime とセキュアタイムスタンプ付きで署名し、Apple の公証サービスに提出します。`Accepted` を確認したら、公証チケットをアプリに添付して検証し、配布用の `.build/WiFiButler.zip` を作成します。通常の `make build` のアプリは上書きしません。

失敗時は配布 ZIP を更新しません。公証が却下された場合は、出力にある `id` を使って `xcrun notarytool log <id> --keychain-profile wifi-butler-notary` で理由を確認してください。

## 使い方

1. WiFi Butler を起動します。Wi-Fi に接続済みならすぐに、未接続なら接続したときに、自動で監視を開始します。
2. 初回は SSID の読み取りに必要な位置情報の利用を許可します。位置座標は取得しません。メニューバーの WiFi Butler のアイコンから **監視を停止** すると、その起動中は自動で再開しません。再開するには **監視を開始** を選びます。
3. すぐにつなぎ直したいときは、メニューまたは **状況・履歴** の **再接続** を押します。接続中に押すと通信が一時的に切れます。**今すぐ確認** で疎通を調べ直すこともできます。自動再接続が有効なら、この確認の結果も再接続の判定に使います。
4. 再接続後に認証ページ候補を検出すると、選択したブラウザで一度だけ開きます。それ以外の場合も、候補が表示されたら手動で開けます。接続先が Wi-Fi 提供者のページであることを確かめ、利用規約への同意やログインはブラウザで行ってください。
5. ブラウザを開いた後、アプリは Apple の疎通確認ページへの HTTPS 通信を再確認します。再接続できない場合は macOS の Wi-Fi メニューで接続し、認証ページが表示されない場合は macOS の Wi-Fi ログイン画面を使ってください。

メニューバーには Wi-Fi ルーターのアイコンを表示します。右側の緑のチェックはインターネット接続済みの目印です。認証ページ候補・想定外の応答・ブラウザ起動失敗なら感嘆符、それ以外は横線を表示します。

ブラウザは Dia、Safari、Google Chrome、Firefox、Microsoft Edge、Brave、Arc、Opera、Vivaldi から選べます。ほかのブラウザも、macOS でデフォルトの Web ブラウザに設定して **「macOS のデフォルト」** を選べば使えます。未インストールのブラウザを指定して開けなかった場合は、別のブラウザを選んで再試行してください。

メニューの **通信速度計測** を開き、**計測を開始** を押すと、接続中の Wi-Fi 経由でインターネットの下り・上り速度を Mbps で表示します。監視を停止していても使用できます。macOS 標準の `networkQuality` を使い、Apple の計測サーバーと通信するためデータ通信量が発生します。自動計測や結果の履歴保存は行いません。

メニューの **DNS 設定** から、デフォルト（自動）、Cloudflare DNS、Google Public DNS を選択して適用できます。選択しただけでは設定は変更されず、**適用** を押したときに IPv4・IPv6 の DNS サーバーをまとめて変更します。

DNS 設定は現在の Wi-Fi サービス全体に適用されます。SSID ごとの設定ではありません。Wi-Fi サービスを一意に特定できない場合は設定を変更しません。

デフォルト（自動）を適用すると、手動指定の DNS サーバーだけを削除します。検索ドメインなど、その他の DNS 設定は保持します。既知のプリセットと一致しない手動 DNS 設定は「カスタム」と表示します。

DNS の変更には macOS の認証が必要です。認証がキャンセルされた場合や、設定の保存・反映に失敗した場合は成功として扱いません。監視や Wi-Fi の再接続に連動した DNS の自動切り替えは行いません。

監視中は通常 30 秒おきに確認し、スリープ中は停止します。履歴はローカルに日時とイベント種類だけを最大 7 日間・300 件保存します。認証 URL、SSID、認証情報、Cookie は履歴に保存しません。

監視中に Wi-Fi 自体が切断された場合は、直前に接続していた SSID への自動再接続を一度試します。Wi-Fi に接続したままでも、Wi-Fi 経由でインターネットへの疎通を 2 回連続で確認できない場合は、同じ SSID につなぎ直します。疎通が回復するか別の SSID に切り替わるまでは、接続中のつなぎ直しを繰り返しません。認証ページを開いたあとは認証操作を中断しません。自動再接続は **状況・履歴** で無効にできます。再接続はパスワード不要のオープンネットワークが対象で、Wi-Fi がオフの場合は行いません。

再接続に失敗し、Wi-Fi が未接続のままの場合は、macOS の Wi-Fi メニューから接続するよう案内します。Wi-Fi に接続すると案内は消えます。

## 技術調査と制約

| 項目 | 採用方針・確認結果 |
| --- | --- |
| SSID・ネットワーク経路 | [CoreWLAN](https://developer.apple.com/documentation/corewlan) の `CWWiFiClient` で SSID を取得し、`NWPathMonitor` で Wi-Fi の経路を確認します。`URLSession` はシステムの経路を使うため、VPN・プロキシなどの影響を受けます。 |
| 再接続 | CoreWLAN で SSID のオープンネットワークを探して接続します。再接続先になる最後の SSID は監視中だけメモリに保持します。実環境のアクセスポイントでの動作は未検証です。 |
| Captive Portal | `captive.apple.com` の既知の HTTPS 応答を疎通判定に使用します。HTTPS だけで判定できない場合のみ HTTP を試し、リダイレクトは自動追跡しません。異なるホストへの同じリダイレクト（または `511` と `Location`）が続いた場合のみ候補を表示します。候補は提供者の真正性を保証しません。別の応答形式のポータルや、一部の通信だけを許可するネットワークは誤判定・見逃しがあり得ます。 |
| ブラウザ | AppleScript や JavaScript は使わず、`NSWorkspace` で選択したブラウザに URL を渡します。起動済みなら既存のインスタンスを使います。 |
| Accessibility | 自動操作の候補実装は、アクセシビリティ権限、フォーカスされたウィンドウ、承認済みの HTTPS URL、一意かつ有効な `AXPress` 対象を要求します。実店舗の Dia/Safari における AX ツリーは未検証で、アプリからは起動しません。現行アプリの利用にアクセシビリティ権限は不要です。 |
| 対応店舗の情報 | ドトールは[公式案内](https://www.doutor.co.jp/dcs/service/dtr-wifi.html)、サンマルクカフェは[公式の店舗情報](https://www.saint-marc-hd.com/saintmarccafe/search/)と[SSID の利用報告](https://realnet-engineering.jp/mobile/saintmarccafe/)を参照しています。どちらも実店舗でのポータル検出から認証成功までの動作は未検証です。事業者の規約やセッション制限は回避しません。 |
| 新幹線車内 Wi-Fi | [JR東海の SSID・利用案内](https://railway.jr-central.co.jp/wireless/shinkansen_free_wifi.html)と[JR西日本の提供区間案内](https://www.jr-odekake.net/railroad/service/shinkansen-wifi.html)を参照しています。メール登録や SNS 認証は手動です。実車内でのポータル検出から認証成功までの動作は未検証です。 |
| DNS 設定 | `SystemConfiguration` の公開 API で現在のネットワークセットから Wi-Fi サービスを特定し、DNS プロトコル設定を変更します。`CoreWLAN` のアクティブな Wi-Fi インターフェース名と照合し、一意に特定できない場合は変更しません。認証には macOS 標準の Authorization Services を使用します。DNS サーバー以外の設定は保持し、監視・再接続時の自動変更は行いません。 |

自動同意の事前承認設定、監視対象 SSID のユーザー設定、設定の永続化、ログイン時の自動起動、終了後のバックグラウンド監視、通知は未対応です。次の段階では、実店舗で正規ポータルの URL・AX 要素を確認し、承認を撤回できる設定を実装してから自動操作の有効化を検討します。
