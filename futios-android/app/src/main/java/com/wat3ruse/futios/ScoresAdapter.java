package com.wat3ruse.futios;

import android.content.Context;
import android.graphics.Typeface;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.BaseAdapter;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

public final class ScoresAdapter extends BaseAdapter {
    public interface Listener {
        void onMatch(Models.MatchItem match);
    }

    private final Context context;
    private final Listener listener;
    private final List<Object> rows = new ArrayList<>();
    private final Set<String> followed = new HashSet<>();

    public ScoresAdapter(Context context, Listener listener) {
        this.context = context;
        this.listener = listener;
    }

    public void setFollowed(Set<String> followedIds) {
        followed.clear();
        if (followedIds != null) followed.addAll(followedIds);
    }

    public void setGroups(List<Models.ScoreGroup> groups) {
        rows.clear();
        List<Models.MatchItem> pinned = new ArrayList<>();
        Map<String, List<Models.MatchItem>> remaining = new LinkedHashMap<>();
        for (Models.ScoreGroup group : groups) {
            for (Models.MatchItem match : group.matches) {
                if (followed.contains(match.homeId) || followed.contains(match.awayId)) {
                    pinned.add(match);
                } else {
                    List<Models.MatchItem> list = remaining.get(group.name);
                    if (list == null) {
                        list = new ArrayList<>();
                        remaining.put(group.name, list);
                    }
                    list.add(match);
                }
            }
        }
        if (!pinned.isEmpty()) {
            rows.add("FOLLOWING");
            rows.addAll(pinned);
        }
        for (Map.Entry<String, List<Models.MatchItem>> entry : remaining.entrySet()) {
            rows.add(entry.getKey().toUpperCase());
            rows.addAll(entry.getValue());
        }
        notifyDataSetChanged();
    }

    @Override public int getCount() { return rows.size(); }
    @Override public Object getItem(int position) { return rows.get(position); }
    @Override public long getItemId(int position) { return position; }

    @Override public int getViewTypeCount() { return 2; }
    @Override public int getItemViewType(int position) {
        return rows.get(position) instanceof String ? 0 : 1;
    }

    @Override public View getView(int position, View convertView, ViewGroup parent) {
        Object item = rows.get(position);
        if (item instanceof String) {
            TextView header = convertView instanceof TextView ? (TextView) convertView : new TextView(context);
            header.setText((String) item);
            header.setTextColor(Ui.MUTED);
            header.setTextSize(10);
            header.setTypeface(Typeface.create("sans-serif", Typeface.BOLD));
            header.setLetterSpacing(0.12f);
            header.setPadding(Ui.dp(context, 16), Ui.dp(context, 16), Ui.dp(context, 16), Ui.dp(context, 6));
            header.setBackgroundColor(Ui.BG);
            return header;
        }

        MatchHolder holder;
        LinearLayout card;
        if (convertView instanceof LinearLayout) {
            card = (LinearLayout) convertView;
            holder = (MatchHolder) card.getTag();
        } else {
            card = buildCard();
            holder = (MatchHolder) card.getTag();
        }

        Models.MatchItem match = (Models.MatchItem) item;
        holder.home.setText(match.home);
        holder.away.setText(match.away);
        holder.score.setText(match.scoreLine());
        holder.status.setText(match.displayStatus());
        holder.status.setTextColor(match.live ? Ui.ACCENT : Ui.MUTED);
        ImageLoader.load(holder.homeLogo, match.homeLogo);
        ImageLoader.load(holder.awayLogo, match.awayLogo);
        card.setOnClickListener(v -> listener.onMatch(match));
        return card;
    }

    private LinearLayout buildCard() {
        LinearLayout card = new LinearLayout(context);
        card.setOrientation(LinearLayout.HORIZONTAL);
        card.setGravity(Gravity.CENTER_VERTICAL);
        card.setPadding(Ui.dp(context, 10), Ui.dp(context, 9), Ui.dp(context, 10), Ui.dp(context, 9));
        card.setBackgroundColor(Ui.CARD);
        card.setLayoutParams(new android.widget.AbsListView.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        LinearLayout homeSide = new LinearLayout(context);
        homeSide.setOrientation(LinearLayout.HORIZONTAL);
        homeSide.setGravity(Gravity.END | Gravity.CENTER_VERTICAL);
        homeSide.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));

        TextView home = Ui.text(context, "", 13, Ui.TEXT);
        home.setGravity(Gravity.END);
        home.setMaxLines(2);
        home.setEllipsize(android.text.TextUtils.TruncateAt.END);
        homeSide.addView(home, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        ImageView homeLogo = logo();
        homeSide.addView(homeLogo, new LinearLayout.LayoutParams(Ui.dp(context, 26), Ui.dp(context, 26)));

        LinearLayout center = new LinearLayout(context);
        center.setOrientation(LinearLayout.VERTICAL);
        center.setGravity(Gravity.CENTER);
        center.setLayoutParams(new LinearLayout.LayoutParams(Ui.dp(context, 84), ViewGroup.LayoutParams.WRAP_CONTENT));
        TextView score = Ui.bold(context, "-", 19, Ui.TEXT);
        score.setGravity(Gravity.CENTER);
        TextView status = Ui.text(context, "", 9, Ui.MUTED);
        status.setGravity(Gravity.CENTER);
        status.setMaxLines(1);
        status.setEllipsize(android.text.TextUtils.TruncateAt.END);
        center.addView(score);
        center.addView(status);

        LinearLayout awaySide = new LinearLayout(context);
        awaySide.setOrientation(LinearLayout.HORIZONTAL);
        awaySide.setGravity(Gravity.START | Gravity.CENTER_VERTICAL);
        awaySide.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        ImageView awayLogo = logo();
        awaySide.addView(awayLogo, new LinearLayout.LayoutParams(Ui.dp(context, 26), Ui.dp(context, 26)));
        TextView away = Ui.text(context, "", 13, Ui.TEXT);
        away.setMaxLines(2);
        away.setEllipsize(android.text.TextUtils.TruncateAt.END);
        awaySide.addView(away, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));

        card.addView(homeSide);
        card.addView(center);
        card.addView(awaySide);

        MatchHolder holder = new MatchHolder();
        holder.home = home;
        holder.away = away;
        holder.score = score;
        holder.status = status;
        holder.homeLogo = homeLogo;
        holder.awayLogo = awayLogo;
        card.setTag(holder);
        return card;
    }

    private ImageView logo() {
        ImageView view = new ImageView(context);
        view.setScaleType(ImageView.ScaleType.FIT_CENTER);
        view.setPadding(Ui.dp(context, 3), 0, Ui.dp(context, 3), 0);
        return view;
    }

    private static final class MatchHolder {
        TextView home;
        TextView away;
        TextView score;
        TextView status;
        ImageView homeLogo;
        ImageView awayLogo;
    }
}
