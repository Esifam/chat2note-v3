package com.moji.notes;

import android.content.Intent;
import android.os.Bundle;
import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {
    @Override
    public void onCreate(Bundle savedInstanceState) {
        registerPlugin(AppIntentPlugin.class);
        super.onCreate(savedInstanceState);
    }

    @Override
    protected void onNewIntent(Intent intent) {
        // singleTask launchMode: a share/process-text intent arriving while the
        // app is already running is delivered here. Persist it as the activity's
        // current intent so AppIntentPlugin.getLaunchIntent() picks it up.
        setIntent(intent);
        super.onNewIntent(intent);
    }
}
