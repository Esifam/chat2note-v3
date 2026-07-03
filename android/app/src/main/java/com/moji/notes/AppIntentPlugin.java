package com.moji.notes;

import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.util.Base64;

import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;

import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;

/**
 * AppIntentPlugin
 *
 * Exposes the launch / share intent that started (or was most recently
 * delivered to) the host {@link MainActivity} so the JS layer can consume
 * shared text or images coming from other Android apps.
 *
 * Registered under the name "AppIntent". JS usage:
 *   const { AppIntent } = Capacitor.Plugins;
 *   const result = await AppIntent.getLaunchIntent();
 *   // result.text  : string | null
 *   // result.image : { dataUrl: string, filename: string, mimeType: string } | null
 *   // result.error : string  (only present when something went wrong)
 *
 * Supported incoming intents:
 *   - ACTION_SEND  type "image/*"  -> reads EXTRA_STREAM (Uri) into a base64 data URL;
 *                                     also surfaces EXTRA_TEXT if present.
 *   - ACTION_SEND  type "text/plain" (or any non-image) -> reads EXTRA_TEXT.
 *   - ACTION_PROCESS_TEXT           -> reads EXTRA_PROCESS_TEXT (text selection popup).
 *
 * The activity uses launchMode="singleTask", so a share/process-text intent that
 * arrives while the app is already running is delivered via onNewIntent. MainActivity
 * calls setIntent(...) in its onNewIntent override so getActivity().getIntent() always
 * returns the most recent intent here.
 */
@com.getcapacitor.Plugin(name = "AppIntent")
public class AppIntentPlugin extends com.getcapacitor.Plugin {

    @com.getcapacitor.PluginMethod(returnType = PluginMethod.RETURN_PROMISE)
    public void getLaunchIntent(PluginCall call) {
        JSObject ret = new JSObject();
        String text = null;
        JSObject image = null;

        try {
            Intent intent = getActivity() != null ? getActivity().getIntent() : null;
            if (intent == null) {
                ret.put("text", JSONObject.NULL);
                ret.put("image", JSONObject.NULL);
                call.resolve(ret);
                return;
            }

            String action = intent.getAction();

            if (Intent.ACTION_SEND.equals(action)) {
                String type = intent.getType();
                if (type != null && type.startsWith("image/")) {
                    // Shared image (optionally accompanied by text)
                    text = intent.getStringExtra(Intent.EXTRA_TEXT);
                    Uri uri = getStreamUri(intent);
                    if (uri != null) {
                        image = readImage(intent, uri);
                    }
                } else {
                    // Plain text share (text/plain or any other textual type)
                    text = intent.getStringExtra(Intent.EXTRA_TEXT);
                }
            } else if (Intent.ACTION_PROCESS_TEXT.equals(action)) {
                // Text selection "process text" action
                CharSequence seq = intent.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT);
                text = seq != null ? seq.toString() : null;
            }

            ret.put("text", text != null ? (Object) text : JSONObject.NULL);
            ret.put("image", image != null ? (Object) image : JSONObject.NULL);
            call.resolve(ret);
        } catch (Exception e) {
            JSObject err = new JSObject();
            err.put("text", JSONObject.NULL);
            err.put("image", JSONObject.NULL);
            String msg = e.getMessage();
            err.put("error", msg != null ? msg : e.getClass().getSimpleName());
            call.resolve(err);
        }
    }

    /**
     * Reads {@link Intent#EXTRA_STREAM} as a Uri, using the typed API on
     * Android 13+ (Tiramisu) to avoid the deprecation warning on older paths.
     */
    @SuppressWarnings("deprecation")
    private Uri getStreamUri(Intent intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            return intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri.class);
        }
        return intent.getParcelableExtra(Intent.EXTRA_STREAM);
    }

    /**
     * Reads the full byte stream referenced by {@code uri} via the content
     * resolver, base64-encodes it, and builds a data URL plus a generated
     * filename whose extension is derived from the intent's MIME type.
     */
    private JSObject readImage(Intent intent, Uri uri) throws Exception {
        String mime = intent.getType();
        if (mime == null || mime.isEmpty()) {
            mime = "image/png";
        }

        InputStream is = getContext().getContentResolver().openInputStream(uri);
        if (is == null) {
            throw new RuntimeException("Unable to open input stream for URI: " + uri);
        }
        try {
            ByteArrayOutputStream buffer = new ByteArrayOutputStream();
            byte[] chunk = new byte[8192];
            int n;
            while ((n = is.read(chunk)) != -1) {
                buffer.write(chunk, 0, n);
            }
            byte[] bytes = buffer.toByteArray();
            String base64 = Base64.encodeToString(bytes, Base64.NO_WRAP);

            String ext;
            if ("image/jpeg".equals(mime) || "image/jpg".equals(mime)) {
                ext = ".jpg";
            } else if ("image/webp".equals(mime)) {
                ext = ".webp";
            } else if ("image/gif".equals(mime)) {
                ext = ".gif";
            } else if ("image/png".equals(mime)) {
                ext = ".png";
            } else {
                ext = ".png";
            }

            String filename = "shared-" + System.currentTimeMillis() + ext;
            String dataUrl = "data:" + mime + ";base64," + base64;

            JSObject img = new JSObject();
            img.put("dataUrl", dataUrl);
            img.put("filename", filename);
            img.put("mimeType", mime);
            return img;
        } finally {
            is.close();
        }
    }
}
