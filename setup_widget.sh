#!/bin/bash
set -e
mkdir -p android/app/src/main/res/layout
mkdir -p android/app/src/main/res/xml
mkdir -p android/app/src/main/kotlin/com/example/uzz_tunnel

cat > android/app/src/main/res/layout/widget_layout.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical"
    android:padding="8dp">
    <TextView
        android:id="@+id/widget_title"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="UZZ TUNNEL"
        android:textColor="#FFFFFF"
        android:textSize="14sp" />
    <TextView
        android:id="@+id/widget_status"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="Disconnected"
        android:textColor="#FF9800"
        android:textSize="12sp" />
</LinearLayout>
EOF

cat > android/app/src/main/res/xml/uzz_widget_info.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"
    android:minWidth="110dp"
    android:minHeight="40dp"
    android:updatePeriodMillis="86400000"
    android:initialLayout="@layout/widget_layout"
    android:resizeMode="horizontal|vertical"
    android:widgetCategory="home_screen" />
EOF

cat > android/app/src/main/kotlin/com/example/uzz_tunnel/UzzWidgetProvider.kt <<'EOF'
package com.example.uzz_tunnel
import android.appwidget.AppWidgetProvider
import android.appwidget.AppWidgetManager
import android.content.Context
class UzzWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {}
}
EOF

cat > /tmp/patch.py <<'PYEOF'
p='android/app/src/main/AndroidManifest.xml'
s=open(p).read()
if 'UzzWidgetProvider' not in s:
    r='<receiver android:name=".UzzWidgetProvider" android:exported="false">\n'
    r+='<intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE" /></intent-filter>\n'
    r+='<meta-data android:name="android.appwidget.provider" android:resource="@xml/uzz_widget_info" />\n'
    r+='</receiver>\n'
    s=s.replace('</application>', r+'</application>')
    open(p,'w').write(s)
PYEOF
python3 /tmp/patch.py
