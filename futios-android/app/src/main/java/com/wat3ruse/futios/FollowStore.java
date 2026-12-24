package com.wat3ruse.futios;

import android.content.Context;
import android.content.SharedPreferences;

import java.util.ArrayList;
import java.util.List;

public final class FollowStore {
    public static class Team {
        public final String id;
        public final String name;
        public final String slug;
        public final boolean nation;

        public Team(String id, String name, String slug, boolean nation) {
            this.id = id;
            this.name = name;
            this.slug = slug;
            this.nation = nation;
        }

        public String encode() {
            return id + "|" + name.replace("|", " ") + "|" + slug + "|" + (nation ? "1" : "0");
        }

        public static Team decode(String value) {
            String[] parts = value.split("\\|");
            if (parts.length < 4) return null;
            return new Team(parts[0], parts[1], parts[2], "1".equals(parts[3]));
        }
    }

    private static final String PREFS = "futios_prefs";
    private static final String KEY = "followed_teams";

    private FollowStore() {}

    private static SharedPreferences prefs(Context context) {
        return context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }

    public static List<Team> followed(Context context) {
        List<Team> teams = new ArrayList<>();
        String raw = prefs(context).getString(KEY, "");
        if (raw == null || raw.isEmpty()) return teams;
        for (String line : raw.split("\n")) {
            Team team = Team.decode(line);
            if (team != null) teams.add(team);
        }
        return teams;
    }

    public static boolean isFollowing(Context context, String id) {
        for (Team team : followed(context)) {
            if (team.id.equals(id)) return true;
        }
        return false;
    }

    public static void toggle(Context context, Team team) {
        List<Team> teams = followed(context);
        boolean removed = false;
        for (int i = 0; i < teams.size(); i++) {
            if (teams.get(i).id.equals(team.id)) {
                teams.remove(i);
                removed = true;
                break;
            }
        }
        if (!removed) teams.add(team);
        StringBuilder raw = new StringBuilder();
        for (Team item : teams) {
            if (raw.length() > 0) raw.append('\n');
            raw.append(item.encode());
        }
        prefs(context).edit().putString(KEY, raw.toString()).apply();
    }
}
