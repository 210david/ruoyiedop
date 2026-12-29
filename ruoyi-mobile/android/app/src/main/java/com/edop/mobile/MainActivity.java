package com.edop.mobile;

import android.os.Bundle;
import android.webkit.WebView;
import androidx.activity.EdgeToEdge;
import androidx.activity.OnBackPressedCallback;
import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        EdgeToEdge.enable(this);

        // 返回手势/返回键：优先回退页面内路由历史，回到首页等根页面无法再返回时最小化到后台
        getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
            @Override
            public void handleOnBackPressed() {
                WebView webView = getBridge() != null ? getBridge().getWebView() : null;
                if (webView == null) {
                    moveTaskToBack(true);
                    return;
                }
                // Android WebView 的 canGoBack() 不统计 history.pushState 产生的 SPA 路由历史（hash 路由），
                // 改由 Vue Router 写入的 history.state.back 判断是否还有上一页
                webView.evaluateJavascript(
                    "(function(){try{var s=window.history.state;if(s&&s.back){window.history.back();return 'back';}return 'root';}catch(e){return 'root';}})()",
                    value -> {
                        if (value == null || !value.contains("back")) {
                            moveTaskToBack(true);
                        }
                    }
                );
            }
        });
    }
}
