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
import java.util.List;

public final class StandingsAdapter extends BaseAdapter {
    private final Context context;
    private final List<Object> rows = new ArrayList<>();

    public StandingsAdapter(Context context) {
        this.context = context;
    }

    public void setGroups(List<Models.StandingGroup> groups) {
        rows.clear();
        for (Models.StandingGroup group : groups) {
            if (group.rows.isEmpty()) continue;
            rows.add(group.name.toUpperCase());
            rows.add("HEADER");
            rows.addAll(group.rows);
        }
        notifyDataSetChanged();
    }

    @Override public int getCount() { return rows.size(); }
    @Override public Object getItem(int position) { return rows.get(position); }
    @Override public long getItemId(int position) { return position; }

    @Override public int getViewTypeCount() { return 3; }
    @Override public int getItemViewType(int position) {
        Object item = rows.get(position);
        if (item instanceof String && "HEADER".equals(item)) return 1;
        return item instanceof String ? 0 : 2;
    }

    @Override public View getView(int position, View convertView, ViewGroup parent) {
        Object item = rows.get(position);
        if (item instanceof String && "HEADER".equals(item)) {
            return headerView(convertView);
        }
        if (item instanceof String) {
            TextView title = convertView instanceof TextView ? (TextView) convertView : new TextView(context);
            title.setText((String) item);
            title.setTextColor(Ui.MUTED);
            title.setTextSize(10);
            title.setTypeface(Typeface.create("sans-serif", Typeface.BOLD));
            title.setLetterSpacing(0.12f);
            title.setPadding(Ui.dp(context, 16), Ui.dp(context, 16), Ui.dp(context, 16), Ui.dp(context, 6));
            return title;
        }

        RowHolder holder;
        LinearLayout row;
        if (convertView instanceof LinearLayout) {
            row = (LinearLayout) convertView;
            holder = (RowHolder) row.getTag();
        } else {
            row = buildRow();
            holder = (RowHolder) row.getTag();
        }

        Models.StandingRow standing = (Models.StandingRow) item;
        holder.rank.setText(standing.rank);
        holder.team.setText(standing.team);
        holder.played.setText(standing.played);
        holder.wins.setText(standing.wins);
        holder.draws.setText(standing.draws);
        holder.losses.setText(standing.losses);
        holder.goalDiff.setText(standing.goalDiff);
        holder.points.setText(standing.points);
        ImageLoader.load(holder.logo, standing.logo);
        return row;
    }

    private View headerView(View convertView) {
        LinearLayout row = convertView instanceof LinearLayout ? (LinearLayout) convertView
                : new LinearLayout(context);
        row.removeAllViews();
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(Ui.dp(context, 16), Ui.dp(context, 5), Ui.dp(context, 16), Ui.dp(context, 5));
        row.setBackgroundColor(Ui.CARD_ALT);
        row.addView(cell("#", 24, Ui.MUTED, true));
        row.addView(cell("TEAM", 0, Ui.MUTED, true), new LinearLayout.LayoutParams(0,
                ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        addStatsHeaders(row);
        return row;
    }

    private void addStatsHeaders(LinearLayout row) {
        row.addView(cell("P", 24, Ui.MUTED, true));
        row.addView(cell("W", 24, Ui.MUTED, true));
        row.addView(cell("D", 24, Ui.MUTED, true));
        row.addView(cell("L", 24, Ui.MUTED, true));
        row.addView(cell("GD", 32, Ui.MUTED, true));
        row.addView(cell("PTS", 34, Ui.ACCENT, true));
    }

    private LinearLayout buildRow() {
        LinearLayout row = new LinearLayout(context);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(Ui.dp(context, 16), Ui.dp(context, 8), Ui.dp(context, 16), Ui.dp(context, 8));
        row.setBackgroundColor(Ui.CARD);

        TextView rank = cell("", 24, Ui.MUTED, false);
        TextView team = cell("", 0, Ui.TEXT, false);
        team.setMaxLines(1);
        team.setEllipsize(android.text.TextUtils.TruncateAt.END);
        team.setPadding(Ui.dp(context, 4), 0, 0, 0);
        ImageView logo = new ImageView(context);
        logo.setScaleType(ImageView.ScaleType.FIT_CENTER);

        LinearLayout teamBox = new LinearLayout(context);
        teamBox.setOrientation(LinearLayout.HORIZONTAL);
        teamBox.setGravity(Gravity.CENTER_VERTICAL);
        teamBox.addView(logo, new LinearLayout.LayoutParams(Ui.dp(context, 20), Ui.dp(context, 20)));
        teamBox.addView(team, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));

        TextView played = cell("", 24, Ui.MUTED, false);
        TextView wins = cell("", 24, Ui.MUTED, false);
        TextView draws = cell("", 24, Ui.MUTED, false);
        TextView losses = cell("", 24, Ui.MUTED, false);
        TextView goalDiff = cell("", 32, Ui.MUTED, false);
        TextView points = cell("", 34, Ui.TEXT, true);

        row.addView(rank);
        row.addView(teamBox, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        row.addView(played);
        row.addView(wins);
        row.addView(draws);
        row.addView(losses);
        row.addView(goalDiff);
        row.addView(points);

        RowHolder holder = new RowHolder();
        holder.rank = rank;
        holder.team = team;
        holder.logo = logo;
        holder.played = played;
        holder.wins = wins;
        holder.draws = draws;
        holder.losses = losses;
        holder.goalDiff = goalDiff;
        holder.points = points;
        row.setTag(holder);
        return row;
    }

    private TextView cell(String value, int widthDp, int color, boolean bold) {
        TextView view = bold ? Ui.bold(context, value, 10, color) : Ui.text(context, value, 11, color);
        view.setGravity(Gravity.CENTER);
        if (widthDp > 0) view.setLayoutParams(new LinearLayout.LayoutParams(Ui.dp(context, widthDp),
                ViewGroup.LayoutParams.WRAP_CONTENT));
        return view;
    }

    private static final class RowHolder {
        TextView rank;
        TextView team;
        ImageView logo;
        TextView played;
        TextView wins;
        TextView draws;
        TextView losses;
        TextView goalDiff;
        TextView points;
    }
}
