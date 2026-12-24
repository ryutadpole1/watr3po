package com.wat3ruse.futios;

import android.content.Context;
import android.graphics.Typeface;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.BaseAdapter;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.List;

public final class FollowAdapter extends BaseAdapter {
    public interface Listener {
        void onTeam(FollowStore.Team team);
    }

    private final Context context;
    private final Listener listener;
    private final List<Object> rows = new ArrayList<>();

    public FollowAdapter(Context context, Listener listener) {
        this.context = context;
        this.listener = listener;
    }

    public void setData(List<FollowStore.Team> followed, List<FollowStore.Team> results) {
        rows.clear();
        if (!followed.isEmpty()) {
            rows.add("FOLLOWED TEAMS");
            rows.addAll(followed);
        }
        if (!results.isEmpty()) {
            rows.add("SEARCH RESULTS");
            rows.addAll(results);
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
            TextView title = convertView instanceof TextView ? (TextView) convertView : new TextView(context);
            title.setText((String) item);
            title.setTextColor(Ui.MUTED);
            title.setTextSize(10);
            title.setTypeface(Typeface.create("sans-serif", Typeface.BOLD));
            title.setLetterSpacing(0.12f);
            title.setPadding(Ui.dp(context, 16), Ui.dp(context, 16), Ui.dp(context, 16), Ui.dp(context, 6));
            return title;
        }

        FollowStore.Team team = (FollowStore.Team) item;
        LinearLayout row;
        if (convertView instanceof LinearLayout) {
            row = (LinearLayout) convertView;
        } else {
            row = new LinearLayout(context);
            row.setOrientation(LinearLayout.HORIZONTAL);
            row.setGravity(Gravity.CENTER_VERTICAL);
            row.setPadding(Ui.dp(context, 16), Ui.dp(context, 11), Ui.dp(context, 16), Ui.dp(context, 11));
            row.setBackgroundColor(Ui.CARD);

            LinearLayout textBox = new LinearLayout(context);
            textBox.setOrientation(LinearLayout.VERTICAL);
            TextView name = Ui.text(context, "", 14, Ui.TEXT);
            name.setTag("name");
            TextView subtitle = Ui.text(context, "", 10, Ui.MUTED);
            subtitle.setTag("subtitle");
            textBox.addView(name);
            textBox.addView(subtitle);
            row.addView(textBox, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            TextView check = Ui.bold(context, "", 20, Ui.ACCENT);
            check.setTag("check");
            row.addView(check);
        }

        TextView name = row.findViewWithTag("name");
        TextView subtitle = row.findViewWithTag("subtitle");
        TextView check = row.findViewWithTag("check");
        name.setText(team.name);
        subtitle.setText(team.nation ? "National team" : team.slug);
        check.setText(FollowStore.isFollowing(context, team.id) ? "✓" : "+");
        check.setTextColor(FollowStore.isFollowing(context, team.id) ? Ui.ACCENT : Ui.MUTED);
        row.setOnClickListener(v -> listener.onTeam(team));
        return row;
    }
}
