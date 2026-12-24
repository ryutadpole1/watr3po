package com.wat3ruse.futios;

import android.os.Handler;
import android.os.Looper;

import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLEncoder;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public final class Api {
    public interface JsonCallback {
        void onJson(JSONObject json, String error);
    }

    private static final ExecutorService IO = Executors.newFixedThreadPool(4);
    private static final Handler MAIN = new Handler(Looper.getMainLooper());
    private static final String UA = "FutiOS-Android/0.1 (Android)";

    private Api() {}

    public static ExecutorService io() { return IO; }

    public static void getJson(final String url, final JsonCallback callback) {
        IO.execute(() -> {
            String error = null;
            JSONObject json = null;
            HttpURLConnection connection = null;
            try {
                connection = (HttpURLConnection) new URL(url).openConnection();
                connection.setConnectTimeout(15000);
                connection.setReadTimeout(20000);
                connection.setRequestProperty("User-Agent", UA);
                connection.setRequestProperty("Accept", "application/json, text/plain, */*");
                connection.setRequestProperty("Referer", "https://www.espn.com/");
                int code = connection.getResponseCode();
                InputStream stream = code >= 400 ? connection.getErrorStream() : connection.getInputStream();
                String body = read(stream);
                if (code < 200 || code >= 300) {
                    error = "HTTP " + code + " from " + host(url);
                } else {
                    json = new JSONObject(body);
                }
            } catch (Exception e) {
                error = friendly(e);
            } finally {
                if (connection != null) connection.disconnect();
            }
            final JSONObject result = json;
            final String resultError = error;
            MAIN.post(() -> callback.onJson(result, resultError));
        });
    }

    public static void fetchScoreboard(String date, JsonCallback callback) {
        getJson("https://site.api.espn.com/apis/site/v2/sports/soccer/all/scoreboard?dates=" + date, callback);
    }

    public static void fetchStandings(String slug, JsonCallback callback) {
        getJson("https://site.api.espn.com/apis/v2/sports/soccer/" + slug + "/standings", callback);
    }

    public static void fetchSummary(String eventId, String slug, JsonCallback callback) {
        String league = slug == null || slug.isEmpty() ? "all" : slug;
        getJson("https://site.api.espn.com/apis/site/v2/sports/soccer/" + league
                + "/summary?event=" + eventId, callback);
    }

    public static void searchTeams(String query, JsonCallback callback) {
        try {
            getJson("https://site.web.api.espn.com/apis/common/v3/search?query="
                    + URLEncoder.encode(query, "UTF-8") + "&limit=30", callback);
        } catch (Exception e) {
            callback.onJson(null, "Invalid search.");
        }
    }

    private static String read(InputStream stream) throws Exception {
        if (stream == null) return "";
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        byte[] buffer = new byte[8192];
        int count;
        while ((count = stream.read(buffer)) != -1) out.write(buffer, 0, count);
        stream.close();
        return out.toString("UTF-8");
    }

    private static String host(String url) {
        try { return new URL(url).getHost(); } catch (Exception e) { return url; }
    }

    private static String friendly(Exception e) {
        String message = e.getMessage();
        if (message == null || message.isEmpty()) message = e.getClass().getSimpleName();
        return "Network error: " + message;
    }
}
