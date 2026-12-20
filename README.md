# 临时邮箱（mail.tm）

iOS App：Swift + WKWebView 内嵌 `MailTM/mailtm-app.html`，API 请求走原生桥（URLSession）绕开 CORS。
Bundle ID `com.huang.mailtm`，显示名「临时邮箱」。

## 打包未签名 IPA
推送到 GitHub 后，Actions 里的 **Build unsigned IPA** 会在 macOS runner 上用 XcodeGen 生成工程、
xcodebuild 无签名编译，产物 `MailTM-unsigned.ipa` 在 workflow 的 Artifacts 里下载，
再用自己的工具签名安装。

## PWA
`mailtm-app.html` 也可单独在 Safari 打开后「添加到主屏幕」。
注意：mail.tm API 的 CORS 只放行 mail.tm 自身域名，纯网页版直连可能被浏览器拦截；
App 版走原生桥不受影响。
