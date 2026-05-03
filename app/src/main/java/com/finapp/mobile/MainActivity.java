package com.finapp.mobile;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.graphics.Color;
import android.net.ConnectivityManager;
import android.net.NetworkInfo;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.Window;
import android.webkit.CookieManager;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.TextView;

public class MainActivity extends Activity {
  private static final String FINAPP_URL = BuildConfig.FINAPP_URL;

  private LinearLayout errorView;
  private ProgressBar progressBar;
  private WebView webView;

  @Override
  protected void onCreate(Bundle savedInstanceState) {
    super.onCreate(savedInstanceState);
    configureWindow();
    setContentView(createContentView());
    configureWebView();

    if (savedInstanceState == null) {
      loadFinApp();
    } else {
      webView.restoreState(savedInstanceState);
    }
  }

  @Override
  protected void onSaveInstanceState(Bundle outState) {
    super.onSaveInstanceState(outState);
    webView.saveState(outState);
  }

  @Override
  public void onBackPressed() {
    if (webView.canGoBack()) {
      webView.goBack();
      return;
    }

    super.onBackPressed();
  }

  private View createContentView() {
    FrameLayout root = new FrameLayout(this);
    root.setBackgroundColor(Color.rgb(7, 10, 15));

    webView = new WebView(this);
    webView.setLayoutParams(new FrameLayout.LayoutParams(
      ViewGroup.LayoutParams.MATCH_PARENT,
      ViewGroup.LayoutParams.MATCH_PARENT
    ));

    progressBar = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal);
    FrameLayout.LayoutParams progressParams = new FrameLayout.LayoutParams(
      ViewGroup.LayoutParams.MATCH_PARENT,
      dp(3)
    );
    progressParams.gravity = Gravity.TOP;
    progressBar.setLayoutParams(progressParams);
    progressBar.setMax(100);
    progressBar.setVisibility(View.GONE);

    errorView = createErrorView();
    errorView.setVisibility(View.GONE);

    root.addView(webView);
    root.addView(progressBar);
    root.addView(errorView);
    return root;
  }

  private LinearLayout createErrorView() {
    LinearLayout layout = new LinearLayout(this);
    layout.setBackgroundColor(Color.rgb(7, 10, 15));
    layout.setGravity(Gravity.CENTER);
    layout.setOrientation(LinearLayout.VERTICAL);
    layout.setPadding(dp(28), dp(28), dp(28), dp(28));
    layout.setLayoutParams(new FrameLayout.LayoutParams(
      ViewGroup.LayoutParams.MATCH_PARENT,
      ViewGroup.LayoutParams.MATCH_PARENT
    ));

    TextView title = new TextView(this);
    title.setText(R.string.load_error_title);
    title.setTextColor(Color.WHITE);
    title.setTextSize(24);
    title.setGravity(Gravity.CENTER);
    title.setTypeface(android.graphics.Typeface.DEFAULT_BOLD);

    TextView message = new TextView(this);
    message.setText(R.string.load_error_message);
    message.setTextColor(Color.rgb(181, 193, 210));
    message.setTextSize(16);
    message.setGravity(Gravity.CENTER);
    LinearLayout.LayoutParams messageParams = new LinearLayout.LayoutParams(
      ViewGroup.LayoutParams.MATCH_PARENT,
      ViewGroup.LayoutParams.WRAP_CONTENT
    );
    messageParams.setMargins(0, dp(12), 0, dp(24));
    message.setLayoutParams(messageParams);

    Button retry = new Button(this);
    retry.setText(R.string.retry);
    retry.setAllCaps(false);
    retry.setOnClickListener(view -> loadFinApp());

    layout.addView(title);
    layout.addView(message);
    layout.addView(retry);
    return layout;
  }

  @SuppressLint("SetJavaScriptEnabled")
  private void configureWebView() {
    WebSettings settings = webView.getSettings();
    settings.setAllowContentAccess(false);
    settings.setAllowFileAccess(false);
    settings.setDatabaseEnabled(true);
    settings.setDomStorageEnabled(true);
    settings.setJavaScriptCanOpenWindowsAutomatically(true);
    settings.setJavaScriptEnabled(true);
    settings.setLoadWithOverviewMode(true);
    settings.setMediaPlaybackRequiresUserGesture(false);
    settings.setUseWideViewPort(true);
    settings.setUserAgentString(settings.getUserAgentString() + " FinAppMobile/0.1.0 Android");

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
      settings.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
      CookieManager.getInstance().setAcceptThirdPartyCookies(webView, true);
    }

    CookieManager.getInstance().setAcceptCookie(true);
    webView.setWebChromeClient(new FinAppChromeClient());
    webView.setWebViewClient(new FinAppWebViewClient());
  }

  private void configureWindow() {
    Window window = getWindow();
    window.setStatusBarColor(Color.rgb(7, 10, 15));
    window.setNavigationBarColor(Color.rgb(7, 10, 15));
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
      window.getAttributes().layoutInDisplayCutoutMode =
        android.view.WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
    }
  }

  private boolean hasNetwork() {
    ConnectivityManager manager = (ConnectivityManager) getSystemService(CONNECTIVITY_SERVICE);
    NetworkInfo info = manager == null ? null : manager.getActiveNetworkInfo();
    return info != null && info.isConnected();
  }

  private void loadFinApp() {
    errorView.setVisibility(View.GONE);
    webView.setVisibility(View.VISIBLE);

    if (!hasNetwork()) {
      showError();
      return;
    }

    webView.loadUrl(FINAPP_URL);
  }

  private void showError() {
    progressBar.setVisibility(View.GONE);
    webView.setVisibility(View.GONE);
    errorView.setVisibility(View.VISIBLE);
  }

  private int dp(int value) {
    return Math.round(value * getResources().getDisplayMetrics().density);
  }

  private final class FinAppChromeClient extends WebChromeClient {
    @Override
    public void onProgressChanged(WebView view, int newProgress) {
      progressBar.setProgress(newProgress);
      progressBar.setVisibility(newProgress >= 100 ? View.GONE : View.VISIBLE);
    }
  }

  private final class FinAppWebViewClient extends WebViewClient {
    @Override
    public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
      Uri uri = request.getUrl();
      String scheme = uri.getScheme();

      if ("http".equalsIgnoreCase(scheme) || "https".equalsIgnoreCase(scheme)) {
        return false;
      }

      try {
        startActivity(new Intent(Intent.ACTION_VIEW, uri));
      } catch (ActivityNotFoundException ignored) {
        return true;
      }
      return true;
    }

    @Override
    public void onPageFinished(WebView view, String url) {
      errorView.setVisibility(View.GONE);
      webView.setVisibility(View.VISIBLE);
      progressBar.setVisibility(View.GONE);
    }

    @Override
    public void onReceivedError(WebView view, WebResourceRequest request, WebResourceError error) {
      if (request.isForMainFrame()) {
        showError();
      }
    }
  }
}

