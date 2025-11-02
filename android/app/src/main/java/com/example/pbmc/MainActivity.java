package com.example.pbmc;

import io.flutter.embedding.android.FlutterFragmentActivity;
import android.os.Bundle;

public class MainActivity extends FlutterFragmentActivity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        setTheme(R.style.NormalTheme); // Ensure MaterialComponents theme is applied
        super.onCreate(savedInstanceState);
    }
}
