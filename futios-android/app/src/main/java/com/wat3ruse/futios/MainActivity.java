package com.wat3ruse.futios;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.graphics.Typeface;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.InputType;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.inputmethod.InputMethodManager;
import android.widget.ArrayAdapter;
import android.widget.BaseAdapter;
import android.widget.Button;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ListView;
import android.widget.ScrollView;
import android.widget.Spinner;
import android.widget.TextView;

import org.json.JSONArray;
import org.json.JSONObject;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;

public final class MainActivity extends Activity {
    private static final String[] TAB_NAMES = {"SCORES", "TABLES", "FOLLOW", "INFO"};

    private FrameLayout content;
    private final TextView[] tabs = new TextView[TAB_NAMES.length];
    private final Handler handler = new Handler(Looper.getMainLooper());
    private int currentTab = -1;
    private int requestSeq;
    private int dayOffset;

    private TextView dateView;
    private TextView scoreStatus;
    private ListView scoreList;
    private ScoresAdapter scoresAdapter;

    private Spinner leagueSpinner;
    private TextView tableStatus;
    private ListView tableList;
    private StandingsAdapter standingsAdapter;
    private int selectedLeague;

    private EditText searchInput;
    private TextView followStatus;
    private ListView followList;
    private FollowAdapter followAdapter;
    private final List<FollowStore.Team> searchResults = new ArrayList<>();

    private final Runnable autoRefresh = new Runnable() {
        @Override public void run() {
            if (isFinishing() || currentTab != 0) return;
            loadScores(false);
            handler.postDelayed(this, 30000);
        }
    };

    @Override protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        if (getWindow() != null) getWindow().setStatusBarColor(Ui.BG);
        View root = buildRoot();
        applyEdgeToEdge(root);
        setContentView(root);
        showTab(0);
    }

    private void applyEdgeToEdge(View root) {
        if (Build.VERSION.SDK_INT < 35) return;
        root.setOnApplyWindowInsetsListener((view, insets) -> {
            view.setPadding(0, insets.getSystemWindowInsetTop(), 0,
                    insets.getSystemWindowInsetBottom());
            return insets;
        });
    }

    @Override protected void onResume() {
        super.onResume();
        handler.removeCallbacks(autoRefresh);
        handler.postDelayed(autoRefresh, 30000);
    }

    @Override protected void onPause() {
        handler.removeCallbacks(autoRefresh);
        super.onPause();
    }

    private View buildRoot() {
        LinearLayout root = Ui.vertical(this);
        root.setBackgroundColor(Ui.BG);
        root.setLayoutParams(new ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT));

        LinearLayout header = Ui.vertical(this);
        header.setPadding(Ui.dp(this, 18), Ui.dp(this, 16), Ui.dp(this, 18), 0);

        LinearLayout titleRow = Ui.horizontal(this);
        TextView title = Ui.bold(this, "FutiOS", 27, Ui.TEXT);
        titleRow.addView(title, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        TextView platform = Ui.bold(this, "ANDROID", 9, Ui.ACCENT);
        platform.setLetterSpacing(0.2f);
        titleRow.addView(platform);
        header.addView(titleRow);

        TextView subtitle = Ui.text(this, "Football scores, tables and match days", 11, Ui.MUTED);
        subtitle.setPadding(0, Ui.dp(this, 2), 0, Ui.dp(this, 12));
        header.addView(subtitle);

        LinearLayout tabRow = Ui.horizontal(this);
        for (int i = 0; i < TAB_NAMES.length; i++) {
            final int index = i;
            TextView tab = Ui.bold(this, TAB_NAMES[i], 10, Ui.MUTED);
            tab.setGravity(Gravity.CENTER);
            tab.setPadding(0, Ui.dp(this, 11), 0, Ui.dp(this, 11));
            tab.setLetterSpacing(0.08f);
            tab.setOnClickListener(v -> showTab(index));
            tabRow.addView(tab, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            tabs[i] = tab;
        }
        header.addView(tabRow);
        header.addView(Ui.divider(this));
        root.addView(header);

        content = new FrameLayout(this);
        content.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        root.addView(content);
        return root;
    }

    private void showTab(int index) {
        currentTab = index;
        for (int i = 0; i < tabs.length; i++) {
            tabs[i].setTextColor(i == index ? Ui.ACCENT : Ui.MUTED);
            tabs[i].setBackgroundColor(i == index ? Ui.CARD_ALT : Ui.BG);
        }
        content.removeAllViews();
        handler.removeCallbacks(autoRefresh);

        if (index == 0) {
            content.addView(buildScoresView());
            loadScores(true);
            handler.postDelayed(autoRefresh, 30000);
        } else if (index == 1) {
            content.addView(buildTablesView());
            loadStandings();
        } else if (index == 2) {
            content.addView(buildFollowView());
            refreshFollow();
        } else {
            content.addView(buildInfoView());
        }
    }

    private View buildScoresView() {
        LinearLayout root = Ui.vertical(this);
        root.setLayoutParams(new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT));

        LinearLayout dateBar = Ui.horizontal(this);
        dateBar.setPadding(Ui.dp(this, 8), Ui.dp(this, 6), Ui.dp(this, 8), Ui.dp(this, 4));

        Button previous = Ui.button(this, "‹");
        previous.setTextSize(24);
        previous.setOnClickListener(v -> changeDay(-1));
        dateBar.addView(previous, new LinearLayout.LayoutParams(Ui.dp(this, 42), Ui.dp(this, 42)));

        LinearLayout center = Ui.vertical(this);
        center.setGravity(Gravity.CENTER);
        dateView = Ui.bold(this, "", 13, Ui.TEXT);
        dateView.setGravity(Gravity.CENTER);
        TextView hint = Ui.text(this, "SCORES", 8, Ui.MUTED);
        hint.setGravity(Gravity.CENTER);
        hint.setLetterSpacing(0.15f);
        center.addView(dateView);
        center.addView(hint);
        dateBar.addView(center, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));

        Button next = Ui.button(this, "›");
        next.setTextSize(24);
        next.setOnClickListener(v -> changeDay(1));
        dateBar.addView(next, new LinearLayout.LayoutParams(Ui.dp(this, 42), Ui.dp(this, 42)));
        root.addView(dateBar);

        scoreStatus = Ui.text(this, "", 10, Ui.MUTED);
        scoreStatus.setPadding(Ui.dp(this, 16), 0, Ui.dp(this, 16), Ui.dp(this, 5));
        root.addView(scoreStatus);

        scoreList = new ListView(this);
        scoreList.setDivider(null);
        scoreList.setSelector(android.R.color.transparent);
        scoreList.setBackgroundColor(Ui.BG);
        scoreList.setPadding(0, 0, 0, Ui.dp(this, 10));
        scoreList.setClipToPadding(false);
        scoresAdapter = new ScoresAdapter(this, this::openMatch);
        scoreList.setAdapter(scoresAdapter);
        root.addView(scoreList, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        updateDateLabel();
        return root;
    }

    private void changeDay(int delta) {
        dayOffset += delta;
        updateDateLabel();
        loadScores(true);
    }

    private void updateDateLabel() {
        Calendar day = Calendar.getInstance();
        day.add(Calendar.DAY_OF_YEAR, dayOffset);
        String formatted = new SimpleDateFormat("EEE d MMM", Locale.US).format(day.getTime());
        if (dayOffset == 0) dateView.setText("TODAY · " + formatted);
        else if (dayOffset == -1) dateView.setText("YESTERDAY · " + formatted);
        else if (dayOffset == 1) dateView.setText("TOMORROW · " + formatted);
        else dateView.setText(formatted.toUpperCase(Locale.US));
    }

    private void loadScores(boolean announce) {
        if (dateView == null) return;
        Calendar day = Calendar.getInstance();
        day.add(Calendar.DAY_OF_YEAR, dayOffset);
        String date = new SimpleDateFormat("yyyyMMdd", Locale.US).format(day.getTime());
        final int request = ++requestSeq;
        if (announce || scoreStatus.getText().length() == 0) scoreStatus.setText("Loading scores…");
        Api.fetchScoreboard(date, (json, error) -> {
            if (request != requestSeq || isFinishing()) return;
            if (error != null) {
                scoreStatus.setText(error);
                return;
            }
            List<Models.ScoreGroup> groups = Models.parseScoreboard(json);
            java.util.Set<String> followedIds = new HashSet<>();
            for (FollowStore.Team team : FollowStore.followed(this)) followedIds.add(team.id);
            scoresAdapter.setFollowed(followedIds);
            scoresAdapter.setGroups(groups);
            int count = 0;
            for (Models.ScoreGroup group : groups) count += group.matches.size();
            scoreStatus.setText(count == 0 ? "No matches on this date." : count + " matches");
        });
    }

    private void openMatch(Models.MatchItem match) {
        Intent intent = new Intent(this, MatchActivity.class);
        intent.putExtra("eventId", match.eventId);
        intent.putExtra("league", match.league);
        intent.putExtra("leagueSlug", match.leagueSlug);
        intent.putExtra("home", match.home);
        intent.putExtra("away", match.away);
        intent.putExtra("homeScore", match.homeScore);
        intent.putExtra("awayScore", match.awayScore);
        intent.putExtra("homeLogo", match.homeLogo);
        intent.putExtra("awayLogo", match.awayLogo);
        intent.putExtra("status", match.status);
        intent.putExtra("state", match.state);
        intent.putExtra("kickoff", match.kickoff);
        intent.putExtra("venue", match.venue);
        startActivity(intent);
    }

    private View buildTablesView() {
        LinearLayout root = Ui.vertical(this);
        root.setLayoutParams(new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT));

        LinearLayout controls = Ui.horizontal(this);
        controls.setPadding(Ui.dp(this, 12), Ui.dp(this, 10), Ui.dp(this, 12), Ui.dp(this, 6));

        leagueSpinner = new Spinner(this);
        ArrayAdapter<String> leagues = new ArrayAdapter<String>(this,
                android.R.layout.simple_spinner_item, leagueNames()) {
            @Override public View getView(int position, View convertView, ViewGroup parent) {
                TextView view = (TextView) super.getView(position, convertView, parent);
                view.setTextColor(Ui.TEXT);
                view.setTextSize(13);
                view.setTypeface(Typeface.create("sans-serif", Typeface.BOLD));
                view.setPadding(0, 0, 0, 0);
                return view;
            }
            @Override public View getDropDownView(int position, View convertView, ViewGroup parent) {
                TextView view = (TextView) super.getDropDownView(position, convertView, parent);
                view.setTextColor(Ui.TEXT);
                view.setBackgroundColor(Ui.CARD);
                view.setPadding(Ui.dp(MainActivity.this, 14), Ui.dp(MainActivity.this, 10),
                        Ui.dp(MainActivity.this, 14), Ui.dp(MainActivity.this, 10));
                return view;
            }
        };
        leagues.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        leagueSpinner.setAdapter(leagues);
        leagueSpinner.setSelection(selectedLeague);
        leagueSpinner.setOnItemSelectedListener(new android.widget.AdapterView.OnItemSelectedListener() {
            @Override public void onItemSelected(android.widget.AdapterView<?> parent, View view,
                                                 int position, long id) {
                if (position == selectedLeague) return;
                selectedLeague = position;
                loadStandings();
            }
            @Override public void onNothingSelected(android.widget.AdapterView<?> parent) {}
        });
        controls.addView(leagueSpinner, new LinearLayout.LayoutParams(0,
                ViewGroup.LayoutParams.WRAP_CONTENT, 1f));

        Button refresh = Ui.button(this, "REFRESH");
        refresh.setTextColor(Ui.ACCENT);
        refresh.setOnClickListener(v -> loadStandings());
        controls.addView(refresh);
        root.addView(controls);

        tableStatus = Ui.text(this, "", 10, Ui.MUTED);
        tableStatus.setPadding(Ui.dp(this, 16), 0, Ui.dp(this, 16), Ui.dp(this, 4));
        root.addView(tableStatus);

        tableList = new ListView(this);
        tableList.setDivider(null);
        tableList.setSelector(android.R.color.transparent);
        tableList.setBackgroundColor(Ui.BG);
        tableList.setClipToPadding(false);
        tableList.setPadding(0, 0, 0, Ui.dp(this, 10));
        standingsAdapter = new StandingsAdapter(this);
        tableList.setAdapter(standingsAdapter);
        root.addView(tableList, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        return root;
    }

    private String[] leagueNames() {
        String[] names = new String[Models.LEAGUES.length];
        for (int i = 0; i < Models.LEAGUES.length; i++) names[i] = Models.LEAGUES[i][0];
        return names;
    }

    private void loadStandings() {
        if (tableStatus == null) return;
        String slug = Models.LEAGUES[selectedLeague][1];
        tableStatus.setText("Loading table…");
        standingsAdapter.setGroups(new ArrayList<>());
        Api.fetchStandings(slug, (json, error) -> {
            if (isFinishing()) return;
            if (error != null) {
                tableStatus.setText(error);
                return;
            }
            List<Models.StandingGroup> groups = Models.parseStandings(json);
            standingsAdapter.setGroups(groups);
            tableStatus.setText(groups.isEmpty() ? "No table available for this competition."
                    : Models.LEAGUES[selectedLeague][0]);
        });
    }

    private View buildFollowView() {
        LinearLayout root = Ui.vertical(this);
        root.setLayoutParams(new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT));

        LinearLayout searchRow = Ui.horizontal(this);
        searchRow.setPadding(Ui.dp(this, 12), Ui.dp(this, 10), Ui.dp(this, 12), Ui.dp(this, 6));

        searchInput = new EditText(this);
        searchInput.setHint("Search clubs or nations");
        searchInput.setHintTextColor(Ui.MUTED);
        searchInput.setTextColor(Ui.TEXT);
        searchInput.setTextSize(13);
        searchInput.setSingleLine(true);
        searchInput.setInputType(InputType.TYPE_CLASS_TEXT);
        searchInput.setBackgroundColor(Ui.CARD);
        searchInput.setPadding(Ui.dp(this, 12), Ui.dp(this, 9), Ui.dp(this, 12), Ui.dp(this, 9));
        searchRow.addView(searchInput, new LinearLayout.LayoutParams(0,
                ViewGroup.LayoutParams.WRAP_CONTENT, 1f));

        Button search = Ui.button(this, "SEARCH");
        search.setTextColor(Ui.ACCENT);
        search.setOnClickListener(v -> runSearch());
        searchRow.addView(search);
        root.addView(searchRow);

        followStatus = Ui.text(this, "", 10, Ui.MUTED);
        followStatus.setPadding(Ui.dp(this, 16), Ui.dp(this, 2), Ui.dp(this, 16), Ui.dp(this, 4));
        root.addView(followStatus);

        followList = new ListView(this);
        followList.setDivider(null);
        followList.setSelector(android.R.color.transparent);
        followList.setBackgroundColor(Ui.BG);
        followList.setClipToPadding(false);
        followList.setPadding(0, 0, 0, Ui.dp(this, 10));
        followAdapter = new FollowAdapter(this, this::toggleFollow);
        followList.setAdapter(followAdapter);
        root.addView(followList, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        return root;
    }

    private void runSearch() {
        String query = searchInput.getText().toString().trim();
        if (query.isEmpty()) return;
        InputMethodManager keyboard = (InputMethodManager) getSystemService(Context.INPUT_METHOD_SERVICE);
        if (keyboard != null) keyboard.hideSoftInputFromWindow(searchInput.getWindowToken(), 0);
        followStatus.setText("Searching…");
        Api.searchTeams(query, (json, error) -> {
            if (isFinishing()) return;
            searchResults.clear();
            if (error != null) {
                followStatus.setText(error);
                refreshFollow();
                return;
            }
            JSONArray items = json == null ? null : json.optJSONArray("items");
            if (items != null) {
                Set<String> seen = new HashSet<>();
                for (int i = 0; i < items.length(); i++) {
                    JSONObject item = items.optJSONObject(i);
                    if (item == null) continue;
                    if (!"team".equals(item.optString("type", ""))
                            || !"soccer".equals(item.optString("sport", ""))) continue;
                    String id = item.optString("id", "");
                    String name = item.optString("displayName", "");
                    String slug = item.optString("defaultLeagueSlug", item.optString("league", ""));
                    if (id.isEmpty() || name.isEmpty() || slug.isEmpty() || !seen.add(id)) continue;
                    searchResults.add(new FollowStore.Team(id, name, slug, isNation(item, slug)));
                }
            }
            followStatus.setText(searchResults.isEmpty() ? "No clubs or nations found."
                    : searchResults.size() + " results");
            refreshFollow();
        });
    }

    private boolean isNation(JSONObject item, String slug) {
        if (slug.startsWith("fifa.") || slug.startsWith("uefa.nations")
                || slug.startsWith("uefa.euro") || slug.startsWith("uefa.w.")
                || slug.startsWith("conmebol.") || slug.startsWith("concacaf.")
                || slug.startsWith("afc.")) return true;
        JSONArray logos = item.optJSONArray("logos");
        if (logos != null) {
            for (int i = 0; i < logos.length(); i++) {
                JSONObject logo = logos.optJSONObject(i);
                String href = logo == null ? "" : logo.optString("href", "");
                if (href.contains("/countries/")) return true;
            }
        }
        return false;
    }

    private void toggleFollow(FollowStore.Team team) {
        FollowStore.toggle(this, team);
        refreshFollow();
        if (currentTab == 0) loadScores(false);
    }

    private void refreshFollow() {
        if (followAdapter == null) return;
        List<FollowStore.Team> followed = FollowStore.followed(this);
        followAdapter.setData(followed, searchResults);
        if (followStatus != null && followStatus.getText().length() == 0) {
            followStatus.setText(followed.isEmpty() ? "Search for a club or nation to follow."
                    : followed.size() + " followed");
        }
    }

    private View buildInfoView() {
        ScrollView scroll = new ScrollView(this);
        scroll.setBackgroundColor(Ui.BG);
        LinearLayout root = Ui.vertical(this);
        root.setPadding(Ui.dp(this, 20), Ui.dp(this, 18), Ui.dp(this, 20), Ui.dp(this, 30));

        root.addView(Ui.bold(this, "FutiOS for Android", 22, Ui.TEXT));
        TextView version = Ui.text(this, "0.1.0 beta · Android 7.0–17", 11, Ui.ACCENT);
        version.setPadding(0, Ui.dp(this, 4), 0, Ui.dp(this, 16));
        root.addView(version);

        root.addView(paragraph("The first Android port of FutiOS. Scores, league tables, team following and match details use the same ESPN public endpoints as the iOS app."));
        root.addView(section("IN THIS BUILD"));
        root.addView(bullet("Yesterday, today and tomorrow scoreboards"));
        root.addView(bullet("League tables with group support"));
        root.addView(bullet("Match events, stats, lineups, venue and TV info"));
        root.addView(bullet("Follow clubs and nations on the device"));
        root.addView(bullet("Bundled roots for older Android 7 trust stores"));

        root.addView(section("NEXT PHASE"));
        root.addView(bullet("Team profiles: overview, news, matches, squad, stats"));
        root.addView(bullet("Transfers and trophies"));
        root.addView(bullet("Player profiles and SofaScore lineups"));
        root.addView(bullet("News and TV listings tabs"));

        root.addView(section("DATA"));
        root.addView(paragraph("Data comes from ESPN's public soccer API. FutiOS is unofficial and is not affiliated with ESPN, SofaScore, FotMob or any league."));

        root.addView(section("SUPPORT"));
        root.addView(paragraph("Minimum Android 7.0 (API 24). Built against Android 17 (API 37). If a screen fails, send the exact error and the competition or match."));
        scroll.addView(root);
        return scroll;
    }

    private TextView section(String title) {
        TextView view = Ui.bold(this, title, 9, Ui.MUTED);
        view.setLetterSpacing(0.15f);
        view.setPadding(0, Ui.dp(this, 18), 0, Ui.dp(this, 6));
        return view;
    }

    private TextView paragraph(String value) {
        TextView view = Ui.text(this, value, 12, Ui.MUTED);
        view.setLineSpacing(0, 1.25f);
        view.setPadding(0, 0, 0, Ui.dp(this, 8));
        return view;
    }

    private TextView bullet(String value) {
        TextView view = Ui.text(this, "•  " + value, 12, Ui.TEXT);
        view.setPadding(0, Ui.dp(this, 3), 0, Ui.dp(this, 3));
        return view;
    }

    @Override protected void onDestroy() {
        handler.removeCallbacksAndMessages(null);
        super.onDestroy();
    }
}
