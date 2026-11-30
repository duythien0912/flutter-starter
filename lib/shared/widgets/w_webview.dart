import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:url_launcher/url_launcher.dart';
import 'package:app_starter/shared/utils/toast_utils.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';

void showWWebview({
  required String url,
  String? title,
  BuildContext? context,
}) {
  if (context == null) {
    throw ArgumentError('Context is required to show webview');
  }

  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (context) => WWebview(
        url: url,
        title: title,
      ),
    ),
  );
}

class WWebview extends StatefulWidget {
  const WWebview({
    super.key,
    required this.url,
    this.title,
    this.showAppBar = true,
    this.backgroundColor,
    this.initialOptions,
    this.gestureRecognizers,
    this.onLoaded,
    this.onLoadFailed,
  });

  final String url;

  final String? title;

  final bool showAppBar;

  final Color? backgroundColor;

  final InAppWebViewSettings? initialOptions;

  final Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers;

  final VoidCallback? onLoaded;

  final ValueChanged<String>? onLoadFailed;

  @override
  State<WWebview> createState() => _WWebviewState();
}

class _WWebviewState extends State<WWebview> {
  late final InAppWebViewSettings _options;

  bool _isLoading = true;
  bool _hasError = false;
  String? _errorMessage;
  double _progress = 0;
  String? _pageTitle;
  InAppWebViewController? _webViewController;
  late final WebviewLoadReporter _loadReporter = WebviewLoadReporter(
    onLoaded: () => widget.onLoaded?.call(),
    onLoadFailed: (reason) => widget.onLoadFailed?.call(reason),
  );

  @override
  void initState() {
    super.initState();
    _options = widget.initialOptions ??
        InAppWebViewSettings(
          useShouldOverrideUrlLoading: true,
          mediaPlaybackRequiresUserGesture: false,
          allowsInlineMediaPlayback: true,
          iframeAllow: "camera; microphone",
          iframeAllowFullscreen: true,
          useOnDownloadStart: true,
          javaScriptEnabled: true,
          transparentBackground: true,
        );
  }

  @override
  void dispose() {
    _webViewController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.backgroundColor ?? WColors.white,
      appBar: widget.showAppBar
          ? _WebviewHeader(
              title: (widget.title != null && widget.title!.isNotEmpty)
                  ? widget.title
                  : _pageTitle,
              onBack: () => Navigator.of(context).pop(),
              onReload: _refresh,
            )
          : null,
      body: Column(
        children: [
          if (_isLoading && _progress > 0 && _progress < 1)
            LinearProgressIndicator(
              value: _progress,
              backgroundColor: WColors.slate200,
              valueColor: const AlwaysStoppedAnimation<Color>(WColors.primary),
              minHeight: 2,
            ),
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    // The error view covers the WebView instead of replacing it, so reload
    // still has a live controller.
    return Stack(
      children: [
        InAppWebView(
          initialUrlRequest: URLRequest(
            url: WebUri(widget.url),
          ),
          initialSettings: _options,
          gestureRecognizers: widget.gestureRecognizers,
          onWebViewCreated: (controller) {
            _webViewController = controller;
          },
          onLoadStart: (controller, url) {
            setState(() {
              _isLoading = true;
              _hasError = false;
              _errorMessage = null;
            });
          },
          onLoadStop: (controller, url) async {
            if (widget.title == null || widget.title!.isEmpty) {
              final title = await controller.getTitle();
              if (mounted && title != null && title.isNotEmpty) {
                setState(() {
                  _pageTitle = title;
                });
              }
            }
            _loadReporter.loaded();
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
          },
          onProgressChanged: (controller, progress) {
            setState(() {
              _progress = progress / 100;
            });
          },
          onReceivedError: (controller, request, error) {
            _loadReporter.failed(
              isForMainFrame: request.isForMainFrame,
              failReason: WebviewLoadReporter.failReasonFor(error.type),
              type: error.type,
            );
            if (!mounted || error.type == WebResourceErrorType.CANCELLED) return;
            setState(() {
              _isLoading = false;
              if (request.isForMainFrame != false) _hasError = true;
            });
          },
          onReceivedHttpError: (controller, request, errorResponse) {
            final bool failed = (errorResponse.statusCode ?? 0) >= 400;
            if (failed) {
              _loadReporter.failed(
                isForMainFrame: request.isForMainFrame,
                failReason: WebviewFailReasons.serverError,
              );
            }
            if (!mounted) return;
            setState(() {
              _isLoading = false;
              if (failed && request.isForMainFrame != false) _hasError = true;
            });
          },
          shouldOverrideUrlLoading: (controller, navigationAction) async {
            final url = navigationAction.request.url?.toString() ?? '';

            if (url.startsWith('tel:') ||
                url.startsWith('mailto:') ||
                url.startsWith('sms:')) {
              final uri = Uri.tryParse(url);
              if (uri != null) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
              return NavigationActionPolicy.CANCEL;
            }

            return NavigationActionPolicy.ALLOW;
          },
          onDownloadStartRequest: (controller, downloadStartRequest) {
            ToastUtils.showInfo(
              AppLocalizations.of(context)!.webviewDownloadStarted,
            );
            // The webview can't save files itself; the browser does the download.
            unawaited(launchUrl(
              downloadStartRequest.url,
              mode: LaunchMode.externalApplication,
            ));
          },
        ),
        if (_isLoading && _progress == 0)
          const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(WColors.primary),
            ),
          ),
        if (_hasError)
          Positioned.fill(
            child: ColoredBox(
              color: widget.backgroundColor ?? WColors.white,
              child: _buildErrorView(context),
            ),
          ),
      ],
    );
  }

  Widget _buildErrorView(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: WColors.orange05,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 40,
                color: WColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              AppLocalizations.of(context)!.webviewLoadFailedTitle,
              style: WTextStyle.headingSmall.copyWith(
                color: WColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ??
                  AppLocalizations.of(context)!.webviewLoadFailedMessage,
              style: WTextStyle.bodyMedium.copyWith(
                color: WColors.slate500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 56),
          ],
        ),
      ),
    );
  }

  void _refresh() async {
    if (context.mounted && mounted) {
      setState(() {
        _isLoading = false;
        _hasError = false;
        _errorMessage = null;
        _progress = 0;
      });
    }
    await _webViewController?.loadUrl(
      urlRequest: URLRequest(url: WebUri(widget.url)),
    );
  }
}

class _WebviewHeader extends StatelessWidget implements PreferredSizeWidget {
  const _WebviewHeader({
    required this.title,
    required this.onBack,
    required this.onReload,
  });

  final String? title;
  final VoidCallback onBack;
  final VoidCallback? onReload;

  @override
  Size get preferredSize => Size.fromHeight(56.fixed);

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return ColoredBox(
      color: WColors.orange10,
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        child: SizedBox(
          height: 56.fixed,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.fw),
            child: Row(
              children: [
                _GhostIconButton(
                  label: AppLocalizations.of(context)!.commonBack,
                  onPressed: onBack,
                  icon: Padding(
                    padding: EdgeInsets.fromLTRB(
                      (24 * .25).fw,
                      (24 * .1111).fw,
                      (24 * .3194).fw,
                      (24 * .111).fw,
                    ),
                    child: SvgPicture.asset(
                      'assets/icons/chevron_left.svg',
                      fit: BoxFit.fill,
                    ),
                  ),
                ),
                SizedBox(width: 12.fw),
                Expanded(
                  child: title == null || title.isEmpty
                      ? const SizedBox.shrink()
                      : Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: WTextStyle.titleXl.figma
                              .copyWith(color: WColors.black),
                        ),
                ),
                if (onReload case final onReload?) ...[
                  SizedBox(width: 12.fw),
                  _GhostIconButton(
                    onPressed: onReload,
                    icon: SvgPicture.asset('assets/icons/undo_2.svg'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GhostIconButton extends StatelessWidget {
  const _GhostIconButton({
    this.label,
    required this.icon,
    required this.onPressed,
  });

  final String? label;
  final Widget icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 48.fixed,
            child: Center(
              child: SizedBox.square(dimension: 24.fw, child: icon),
            ),
          ),
        ),
      ),
    );
  }
}

class WWebviewPage extends StatelessWidget {
  const WWebviewPage({
    super.key,
    required this.url,
    this.title,
  });

  final String url;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return WWebview(
      url: url,
      title: title,
    );
  }
}

extension WebviewNavigation on BuildContext {
  void openWebview({
    required String url,
    String? title,
  }) {
    Navigator.of(this).push(
      MaterialPageRoute(
        builder: (context) => WWebview(
          url: url,
          title: title,
        ),
      ),
    );
  }

  void pushWebview({
    required String url,
    String? title,
  }) {
    GoRouter.of(this).push(
      '/webview',
      extra: {
        'url': url,
        'title': title,
      },
    );
  }
}

class WInlineHtmlView extends StatefulWidget {
  const WInlineHtmlView({
    super.key,
    required this.html,
    this.css = '',
  });

  final String html;

  final String css;

  @override
  State<WInlineHtmlView> createState() => _WInlineHtmlViewState();
}

class _WInlineHtmlViewState extends State<WInlineHtmlView> {
  double _height = 1;
  InAppWebViewController? _webViewController;

  @override
  void dispose() {
    _webViewController?.dispose();
    super.dispose();
  }

  String get _html => md.markdownToHtml(widget.html);

  String get _htmlDocument => '''<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    font-family: -apple-system, 'Roboto', sans-serif;
    font-size: 16px;
    font-weight: 400;
    color: #334155;
    line-height: 1.6;
    background: transparent;
  }
  p, li {
    font-size: 16px;
    font-weight: 400;
    color: #334155;
    line-height: 1.6;
  }
  strong, b {
    font-size: 16px;
    font-weight: 700;
    color: #0F172A;
  }
  ul, ol {
    padding-left: 1.5em;
  }
  ul li::marker, ol li::marker {
    color: #334155;
  }
  ${widget.css}
</style>
</head>
<body>$_html</body>
</html>''';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _height,
      child: InAppWebView(
        initialData: InAppWebViewInitialData(
          data: _htmlDocument,
          mimeType: 'text/html',
          encoding: 'utf-8',
        ),
        initialSettings: InAppWebViewSettings(
          transparentBackground: true,
          disableVerticalScroll: true,
          disableHorizontalScroll: true,
          supportZoom: false,
          cacheEnabled: true,
        ),
        onWebViewCreated: (controller) {
          _webViewController = controller;
        },
        onLoadStop: (controller, url) async {
          final height = await controller.evaluateJavascript(
            source: 'document.documentElement.scrollHeight;',
          );
          if (height != null && mounted) {
            setState(() {
              _height = double.tryParse(height.toString()) ?? _height;
            });
          }
        },
      ),
    );
  }
}

abstract class WebviewFailReasons {
  static const networkError = 'network-error';
  static const serverError = 'server-error';
  static const timeout = 'timeout';
}

class WebviewLoadReporter {
  WebviewLoadReporter({this.onLoaded, this.onLoadFailed});

  final VoidCallback? onLoaded;
  final ValueChanged<String>? onLoadFailed;
  bool _reported = false;

  void loaded() {
    if (_reported) return;
    _reported = true;
    onLoaded?.call();
  }

  void failed({
    required bool? isForMainFrame,
    required String failReason,
    WebResourceErrorType? type,
  }) {
    if (type == WebResourceErrorType.CANCELLED) return;
    if (_reported || isForMainFrame == false) return;
    _reported = true;
    onLoadFailed?.call(failReason);
  }

  static String failReasonFor(WebResourceErrorType type) {
    if (type == WebResourceErrorType.TIMEOUT) {
      return WebviewFailReasons.timeout;
    }
    if (type == WebResourceErrorType.HOST_LOOKUP ||
        type == WebResourceErrorType.CANNOT_CONNECT_TO_HOST ||
        type == WebResourceErrorType.NOT_CONNECTED_TO_INTERNET ||
        type == WebResourceErrorType.NETWORK_CONNECTION_LOST) {
      return WebviewFailReasons.networkError;
    }
    return WebviewFailReasons.serverError;
  }
}
