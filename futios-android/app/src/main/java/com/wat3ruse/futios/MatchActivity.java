package com.wat3ruse.futios;

import android.app.Activity;
import android.content.Intent;
import android.os.Build;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import java.util.List;

public final class MatchActivity extends Activity {
    private Models.MatchItem match;
    private String eventId;
    private String leagueSlug;
    private LinearLayout body;
    private LinearLayout headerScore;
    private TextView statusView;
    private int requestSeq;

    @Override protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        if (getWindow() != null) getWindow().setStatusBarColor(Ui.BG);
        match = new Models.MatchItem();
        Intent intent = getIntent();
        eventId = intent.getStringExtra("eventId");
        leagueSlug = intent.getStringExtra("leagueSlug");
        match.league = value(intent.getStringExtra("league"));
        match.home = value(intent.getStringExtra("home"));
        match.away = value(intent.getStringExtra("away"));
        match.homeScore = value(intent.getStringExtra("homeScore"));
        match.awayScore = value(intent.getStringExtra("awayScore"));
        match.homeLogo = value(intent.getStringExtra("homeLogo"));
        match.awayLogo = value(intent.getStringExtra("awayLogo"));
        match.status = value(intent.getStringExtra("status"));
        match.state = value(intent.getStringExtra("state"));
        match.kickoff = value(intent.getStringExtra("kickoff"));
        match.venue = value(intent.getStringExtra("venue"));
        match.live = "in".equals(match.state);
        View root = buildRoot();
        applyEdgeToEdge(root);
        setContentView(root);
        load();
    }

    private void applyEdgeToEdge(View root) {
        if (Build.VERSION.SDK_INT < 35) return;
        root.setOnApplyWindowInsetsListener((view, insets) -> {
            view.setPadding(0, insets.getSystemWindowInsetTop(), 0,
                    insets.getSystemWindowInsetBottom());
            return insets;
        });
    }

    private View buildRoot() {
        LinearLayout root = Ui.vertical(this);
        root.setBackgroundColor(Ui.BG);

        LinearLayout bar = Ui.horizontal(this);
        bar.setPadding(Ui.dp(this, 6), Ui.dp(this, 6), Ui.dp(this, 10), Ui.dp(this, 6));
        Button back = Ui.button(this, "‹");
        back.setTextSize(26);
        back.setContentDescription("Back");
        back.setOnClickListener(v -> finish());
        bar.addView(back, new LinearLayout.LayoutParams(Ui.dp(this, 42), Ui.dp(this, 42)));

        TextView title = Ui.bold(this, "MATCH", 11, Ui.MUTED);
        title.setLetterSpacing(0.16f);
        bar.addView(title, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));

        Button refresh = Ui.button(this, "REFRESH");
        refresh.setTextColor(Ui.ACCENT);
        refresh.setOnClickListener(v -> load());
        bar.addView(refresh);
        root.addView(bar);
        root.addView(Ui.divider(this));

        ScrollView scroll = new ScrollView(this);
        scroll.setBackgroundColor(Ui.BG);
        LinearLayout content = Ui.vertical(this);
        content.setPadding(Ui.dp(this, 12), Ui.dp(this, 10), Ui.dp(this, 12), Ui.dp(this, 28));
        headerScore = buildScoreHeader();
        content.addView(headerScore);
        body = Ui.vertical(this);
        content.addView(body, Ui.matchWrap());
        scroll.addView(content);
        root.addView(scroll, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        return root;
    }

    private LinearLayout buildScoreHeader() {
        LinearLayout card = Ui.vertical(this);
        card.setBackgroundColor(Ui.CARD);
        card.setPadding(Ui.dp(this, 12), Ui.dp(this, 14), Ui.dp(this, 12), Ui.dp(this, 14));

        LinearLayout row = Ui.horizontal(this);
        LinearLayout home = teamSide(true);
        LinearLayout center = Ui.vertical(this);
        center.setGravity(Gravity.CENTER);
        center.setLayoutParams(new LinearLayout.LayoutParams(Ui.dp(this, 100),
                ViewGroup.LayoutParams.WRAP_CONTENT));
        TextView score = Ui.bold(this, match.scoreLine(), 30, Ui.TEXT);
        score.setGravity(Gravity.CENTER);
        statusView = Ui.text(this, match.displayStatus(), 10, match.live ? Ui.ACCENT : Ui.MUTED);
        statusView.setGravity(Gravity.CENTER);
        center.addView(score);
        center.addView(statusView);
        LinearLayout away = teamSide(false);

        row.addView(home, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        row.addView(center);
        row.addView(away, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        card.addView(row);

        String meta = "";
        if (!match.league.isEmpty()) meta = match.league;
        if (!match.kickoff.isEmpty()) meta += (meta.isEmpty() ? "" : " · ") + match.kickoff;
        if (!meta.isEmpty()) {
            TextView line = Ui.text(this, meta, 10, Ui.MUTED);
            line.setGravity(Gravity.CENTER);
            line.setPadding(0, Ui.dp(this, 10), 0, 0);
            card.addView(line);
        }
        return card;
    }

    private LinearLayout teamSide(boolean home) {
        LinearLayout side = Ui.vertical(this);
        side.setGravity(Gravity.CENTER);
        ImageView logo = new ImageView(this);
        logo.setScaleType(ImageView.ScaleType.FIT_CENTER);
        side.addView(logo, new LinearLayout.LayoutParams(Ui.dp(this, 52), Ui.dp(this, 52)));
        TextView name = Ui.bold(this, home ? match.home : match.away, 13, Ui.TEXT);
        name.setGravity(Gravity.CENTER);
        name.setMaxLines(2);
        name.setEllipsize(android.text.TextUtils.TruncateAt.END);
        name.setPadding(0, Ui.dp(this, 5), 0, 0);
        side.addView(name, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT));
        ImageLoader.load(logo, home ? match.homeLogo : match.awayLogo);
        return side;
    }

    private void load() {
        if (eventId == null || eventId.isEmpty()) {
            renderError("This match has no ESPN id.");
            return;
        }
        int request = ++requestSeq;
        statusView.setText("Loading…");
        statusView.setTextColor(Ui.MUTED);
        Api.fetchSummary(eventId, leagueSlug, (json, error) -> {
            if (request != requestSeq || isFinishing()) return;
            if (error != null) {
                renderError(error);
                return;
            }
            Models.Detail detail = Models.parseSummary(json, match);
            render(detail);
        });
    }

    private void render(Models.Detail detail) {
        match = detail.match;
        ViewGroup parent = (ViewGroup) headerScore.getParent();
        int headerIndex = parent.indexOfChild(headerScore);
        parent.removeView(headerScore);
        headerScore = buildScoreHeader();
        parent.addView(headerScore, headerIndex);
        body.removeAllViews();

        if (!detail.events.isEmpty()) {
            body.addView(section("MATCH EVENTS"));
            for (Models.EventLine event : detail.events) {
                LinearLayout row = Ui.horizontal(this);
                row.setPadding(Ui.dp(this, 4), Ui.dp(this, 6), Ui.dp(this, 4), Ui.dp(this, 6));
                TextView clock = Ui.bold(this, event.clock, 11, Ui.ACCENT);
                clock.setMinWidth(Ui.dp(this, 42));
                row.addView(clock);
                TextView text = Ui.text(this, event.text, 12, Ui.TEXT);
                text.setPadding(Ui.dp(this, 6), 0, 0, 0);
                row.addView(text, new LinearLayout.LayoutParams(0,
                        ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
                body.addView(row);
                body.addView(Ui.divider(this));
            }
        }

        if (!detail.stats.isEmpty()) {
            body.addView(section("STATS"));
            LinearLayout names = Ui.horizontal(this);
            names.setPadding(Ui.dp(this, 4), 0, Ui.dp(this, 4), Ui.dp(this, 4));
            TextView homeName = Ui.bold(this, shortName(match.home), 10, Ui.MUTED);
            homeName.setGravity(Gravity.START);
            names.addView(homeName, new LinearLayout.LayoutParams(0,
                    ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            TextView awayName = Ui.bold(this, shortName(match.away), 10, Ui.MUTED);
            awayName.setGravity(Gravity.END);
            names.addView(awayName, new LinearLayout.LayoutParams(0,
                    ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            body.addView(names);

            for (Models.StatLine stat : detail.stats) {
                LinearLayout row = Ui.horizontal(this);
                row.setPadding(Ui.dp(this, 4), Ui.dp(this, 7), Ui.dp(this, 4), Ui.dp(this, 7));
                TextView home = Ui.bold(this, stat.home, 11, Ui.TEXT);
                home.setGravity(Gravity.START);
                row.addView(home, new LinearLayout.LayoutParams(0,
                        ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
                TextView label = Ui.text(this, stat.name, 10, Ui.MUTED);
                label.setGravity(Gravity.CENTER);
                row.addView(label, new LinearLayout.LayoutParams(Ui.dp(this, 112),
                        ViewGroup.LayoutParams.WRAP_CONTENT));
                TextView away = Ui.bold(this, stat.away, 11, Ui.TEXT);
                away.setGravity(Gravity.END);
                row.addView(away, new LinearLayout.LayoutParams(0,
                        ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
                body.addView(row);
            }
        }

        if (!detail.lineups.isEmpty()) {
            for (Models.LineupTeam lineup : detail.lineups) {
                body.addView(section(lineup.team.toUpperCase()));
                addLineup("STARTING XI", lineup.starters);
                addLineup("SUBSTITUTES", lineup.subs);
            }
        }

        if (!detail.info.isEmpty()) {
            body.addView(section("MATCH INFO"));
            for (String[] info : detail.info) {
                LinearLayout row = Ui.horizontal(this);
                row.setPadding(Ui.dp(this, 4), Ui.dp(this, 6), Ui.dp(this, 4), Ui.dp(this, 6));
                TextView label = Ui.text(this, info[0], 11, Ui.MUTED);
                label.setMinWidth(Ui.dp(this, 95));
                row.addView(label);
                TextView value = Ui.text(this, info[1], 12, Ui.TEXT);
                row.addView(value, new LinearLayout.LayoutParams(0,
                        ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
                body.addView(row);
            }
        }

        if (detail.events.isEmpty() && detail.stats.isEmpty() && detail.lineups.isEmpty()) {
            TextView empty = Ui.text(this, "No match details are available yet.", 12, Ui.MUTED);
            empty.setGravity(Gravity.CENTER);
            empty.setPadding(0, Ui.dp(this, 40), 0, 0);
            body.addView(empty);
        }
        statusView.setText(match.displayStatus());
        statusView.setTextColor(match.live ? Ui.ACCENT : Ui.MUTED);
    }

    private void addLineup(String title, List<Models.LineupPlayer> players) {
        if (players.isEmpty()) return;
        TextView heading = Ui.bold(this, title, 9, Ui.ACCENT);
        heading.setPadding(Ui.dp(this, 4), Ui.dp(this, 10), 0, Ui.dp(this, 4));
        body.addView(heading);
        for (Models.LineupPlayer player : players) {
            LinearLayout row = Ui.horizontal(this);
            row.setPadding(Ui.dp(this, 4), Ui.dp(this, 4), Ui.dp(this, 4), Ui.dp(this, 4));
            TextView number = Ui.bold(this, player.number, 10, Ui.MUTED);
            number.setMinWidth(Ui.dp(this, 26));
            row.addView(number);
            TextView name = Ui.text(this, player.name, 12, Ui.TEXT);
            row.addView(name, new LinearLayout.LayoutParams(0,
                    ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            TextView position = Ui.bold(this, player.position, 9, Ui.MUTED);
            row.addView(position);
            body.addView(row);
        }
    }

    private void renderError(String message) {
        if (body == null) return;
        body.removeAllViews();
        TextView error = Ui.text(this, message, 12, Ui.RED);
        error.setGravity(Gravity.CENTER);
        error.setPadding(0, Ui.dp(this, 40), 0, 0);
        body.addView(error);
        statusView.setText("Could not load match");
        statusView.setTextColor(Ui.RED);
    }

    private TextView section(String title) {
        TextView view = Ui.bold(this, title, 9, Ui.MUTED);
        view.setLetterSpacing(0.15f);
        view.setPadding(Ui.dp(this, 4), Ui.dp(this, 18), 0, Ui.dp(this, 4));
        return view;
    }

    private String shortName(String value) {
        if (value == null || value.length() <= 3) return value == null ? "" : value;
        return value.length() > 16 ? value.substring(0, 15) + "…" : value;
    }

    private String value(String value) {
        return value == null ? "" : value;
    }
}
