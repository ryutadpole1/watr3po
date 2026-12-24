package com.wat3ruse.futios;

import org.json.JSONArray;
import org.json.JSONObject;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.TimeZone;

public final class Models {
    private Models() {}

    public static final String[][] LEAGUES = {
            {"Premier League", "eng.1"},
            {"LaLiga", "esp.1"},
            {"Serie A", "ita.1"},
            {"Bundesliga", "ger.1"},
            {"Ligue 1", "fra.1"},
            {"Champions League", "uefa.champions"},
            {"Europa League", "uefa.europa"},
            {"MLS", "usa.1"},
            {"Liga MX", "mex.1"},
            {"Eredivisie", "ned.1"},
            {"Primeira Liga", "por.1"},
            {"Super Lig", "tur.1"},
            {"Brasileirao", "bra.1"},
            {"World Cup", "fifa.world"},
            {"Nations League", "uefa.nations"},
            {"European Championship", "uefa.euro"},
            {"Copa America", "conmebol.america"},
            {"Gold Cup", "concacaf.gold"},
            {"International Friendly", "fifa.friendly"}
    };

    private static final java.util.Map<String, String[]> LEAGUE_BY_ID = new java.util.HashMap<>();
    static {
        LEAGUE_BY_ID.put("700", new String[]{"Premier League", "eng.1"});
        LEAGUE_BY_ID.put("740", new String[]{"LaLiga", "esp.1"});
        LEAGUE_BY_ID.put("730", new String[]{"Serie A", "ita.1"});
        LEAGUE_BY_ID.put("720", new String[]{"Bundesliga", "ger.1"});
        LEAGUE_BY_ID.put("710", new String[]{"Ligue 1", "fra.1"});
        LEAGUE_BY_ID.put("775", new String[]{"Champions League", "uefa.champions"});
        LEAGUE_BY_ID.put("770", new String[]{"MLS", "usa.1"});
        LEAGUE_BY_ID.put("760", new String[]{"Liga MX", "mex.1"});
        LEAGUE_BY_ID.put("725", new String[]{"Eredivisie", "ned.1"});
        LEAGUE_BY_ID.put("715", new String[]{"Primeira Liga", "por.1"});
        LEAGUE_BY_ID.put("3946", new String[]{"Super Lig", "tur.1"});
        LEAGUE_BY_ID.put("630", new String[]{"Brasileirao", "bra.1"});
        LEAGUE_BY_ID.put("606", new String[]{"World Cup", "fifa.world"});
        LEAGUE_BY_ID.put("2395", new String[]{"Nations League", "uefa.nations"});
        LEAGUE_BY_ID.put("781", new String[]{"European Championship", "uefa.euro"});
        LEAGUE_BY_ID.put("780", new String[]{"Copa America", "conmebol.america"});
        LEAGUE_BY_ID.put("4004", new String[]{"Gold Cup", "concacaf.gold"});
        LEAGUE_BY_ID.put("3922", new String[]{"International Friendly", "fifa.friendly"});
    }

    public static class MatchItem {
        public String eventId = "";
        public String league = "Soccer";
        public String leagueSlug = "";
        public String home = "";
        public String away = "";
        public String homeId = "";
        public String awayId = "";
        public String homeScore = "0";
        public String awayScore = "0";
        public String homeLogo = "";
        public String awayLogo = "";
        public String status = "";
        public String state = "pre";
        public String kickoff = "";
        public String venue = "";
        public boolean live;

        public String scoreLine() {
            if ("pre".equals(state)) return "-";
            return homeScore + " - " + awayScore;
        }

        public String displayStatus() {
            if (live) return "LIVE  " + status;
            return status;
        }
    }

    public static class ScoreGroup {
        public final String name;
        public final List<MatchItem> matches = new ArrayList<>();
        public ScoreGroup(String name) { this.name = name; }
    }

    public static class StandingRow {
        public String rank = "";
        public String team = "";
        public String teamId = "";
        public String logo = "";
        public String played = "";
        public String wins = "";
        public String draws = "";
        public String losses = "";
        public String goalDiff = "";
        public String points = "";
    }

    public static class StandingGroup {
        public final String name;
        public final List<StandingRow> rows = new ArrayList<>();
        public StandingGroup(String name) { this.name = name; }
    }

    public static class EventLine {
        public String clock = "";
        public String text = "";
        public String type = "";
    }

    public static class StatLine {
        public String name = "";
        public String home = "-";
        public String away = "-";
    }

    public static class LineupPlayer {
        public String number = "";
        public String name = "";
        public String position = "";
        public boolean starter;
    }

    public static class LineupTeam {
        public String team = "";
        public final List<LineupPlayer> starters = new ArrayList<>();
        public final List<LineupPlayer> subs = new ArrayList<>();
    }

    public static class Detail {
        public MatchItem match;
        public final List<EventLine> events = new ArrayList<>();
        public final List<StatLine> stats = new ArrayList<>();
        public final List<String[]> info = new ArrayList<>();
        public final List<LineupTeam> lineups = new ArrayList<>();
        public String error = "";
    }

    public static List<ScoreGroup> parseScoreboard(JSONObject json) {
        LinkedHashMap<String, ScoreGroup> groups = new LinkedHashMap<>();
        JSONArray events = json == null ? null : json.optJSONArray("events");
        if (events == null) return new ArrayList<>();

        for (int i = 0; i < events.length(); i++) {
            JSONObject event = events.optJSONObject(i);
            if (event == null) continue;
            MatchItem match = parseMatch(event);
            if (match.home.isEmpty() && match.away.isEmpty()) continue;
            ScoreGroup group = groups.get(match.league);
            if (group == null) {
                group = new ScoreGroup(match.league);
                groups.put(match.league, group);
            }
            group.matches.add(match);
        }
        return new ArrayList<>(groups.values());
    }

    private static MatchItem parseMatch(JSONObject event) {
        MatchItem match = new MatchItem();
        match.eventId = event.optString("id", "");
        match.kickoff = formatDate(event.optString("date", ""));

        JSONObject league = event.optJSONObject("league");
        JSONArray competitions = event.optJSONArray("competitions");
        JSONObject competition = competitions != null ? competitions.optJSONObject(0) : null;
        if (league == null && competition != null) league = competition.optJSONObject("league");
        if (league != null) {
            match.league = league.optString("name", "Soccer");
            match.leagueSlug = league.optString("slug", "");
        } else {
            applyLeagueFromUid(match, event.optString("uid", ""));
        }
        if (competition == null) return match;

        JSONObject status = competition.optJSONObject("status");
        JSONObject statusType = status == null ? null : status.optJSONObject("type");
        if (statusType != null) {
            match.state = statusType.optString("state", "pre");
            match.status = statusType.optString("shortDetail",
                    statusType.optString("detail", ""));
        }
        match.live = "in".equals(match.state);

        JSONObject venue = competition.optJSONObject("venue");
        if (venue != null) match.venue = venue.optString("fullName", "");

        JSONArray competitors = competition.optJSONArray("competitors");
        if (competitors != null) {
            for (int j = 0; j < competitors.length(); j++) {
                JSONObject competitor = competitors.optJSONObject(j);
                if (competitor == null) continue;
                JSONObject team = competitor.optJSONObject("team");
                if (team == null) continue;
                String side = competitor.optString("homeAway", "");
                String name = team.optString("displayName",
                        team.optString("shortDisplayName", team.optString("name", "")));
                String id = team.optString("id", "");
                String logo = logoFor(team);
                String score = scoreFor(competitor);
                if ("home".equals(side)) {
                    match.home = name; match.homeId = id; match.homeLogo = logo; match.homeScore = score;
                } else if ("away".equals(side)) {
                    match.away = name; match.awayId = id; match.awayLogo = logo; match.awayScore = score;
                }
            }
        }
        return match;
    }

    private static void applyLeagueFromUid(MatchItem match, String uid) {
        int marker = uid.indexOf("~l:");
        if (marker < 0) return;
        String rest = uid.substring(marker + 3);
        int end = rest.indexOf('~');
        String id = end < 0 ? rest : rest.substring(0, end);
        String[] info = LEAGUE_BY_ID.get(id);
        if (info != null) {
            match.league = info[0];
            match.leagueSlug = info[1];
        }
    }

    public static List<StandingGroup> parseStandings(JSONObject json) {
        List<StandingGroup> groups = new ArrayList<>();
        if (json == null) return groups;
        JSONArray children = json.optJSONArray("children");
        if (children != null && children.length() > 0) {
            for (int i = 0; i < children.length(); i++) {
                JSONObject child = children.optJSONObject(i);
                if (child == null) continue;
                JSONObject standings = child.optJSONObject("standings");
                if (standings == null) continue;
                StandingGroup group = new StandingGroup(child.optString("name", "Table"));
                parseStandingEntries(standings, group);
                if (!group.rows.isEmpty()) groups.add(group);
            }
        } else {
            JSONObject standings = json.optJSONObject("standings");
            if (standings != null) {
                StandingGroup group = new StandingGroup(json.optString("name", "Table"));
                parseStandingEntries(standings, group);
                if (!group.rows.isEmpty()) groups.add(group);
            }
        }
        return groups;
    }

    private static void parseStandingEntries(JSONObject standings, StandingGroup group) {
        JSONArray entries = standings.optJSONArray("entries");
        if (entries == null) return;
        for (int i = 0; i < entries.length(); i++) {
            JSONObject entry = entries.optJSONObject(i);
            if (entry == null) continue;
            JSONObject team = entry.optJSONObject("team");
            if (team == null) continue;
            StandingRow row = new StandingRow();
            row.team = team.optString("displayName",
                    team.optString("shortDisplayName", team.optString("name", "")));
            row.teamId = team.optString("id", "");
            row.logo = logoFor(team);
            row.played = stat(entry, "gamesPlayed");
            row.wins = stat(entry, "wins");
            row.draws = stat(entry, "ties");
            row.losses = stat(entry, "losses");
            row.goalDiff = stat(entry, "pointDifferential");
            if (row.goalDiff.isEmpty()) row.goalDiff = stat(entry, "goalDifference");
            row.points = stat(entry, "points");
            row.rank = stat(entry, "rank");
            if (row.rank.isEmpty()) row.rank = String.valueOf(i + 1);
            group.rows.add(row);
        }
    }

    public static Detail parseSummary(JSONObject json, MatchItem base) {
        Detail detail = new Detail();
        detail.match = base;
        if (json == null) {
            detail.error = "Empty match response.";
            return detail;
        }

        JSONObject header = json.optJSONObject("header");
        JSONArray competitions = header == null ? null : header.optJSONArray("competitions");
        JSONObject competition = competitions != null ? competitions.optJSONObject(0) : null;
        JSONObject headerLeague = header == null ? null : header.optJSONObject("league");
        if (headerLeague != null) {
            detail.match.league = headerLeague.optString("name", detail.match.league);
            detail.match.leagueSlug = headerLeague.optString("slug", detail.match.leagueSlug);
        }
        if (competition != null) {
            JSONObject status = competition.optJSONObject("status");
            JSONObject statusType = status == null ? null : status.optJSONObject("type");
            if (statusType != null) {
                detail.match.state = statusType.optString("state", detail.match.state);
                detail.match.status = statusType.optString("shortDetail",
                        statusType.optString("detail", detail.match.status));
                detail.match.live = "in".equals(detail.match.state);
            }
            JSONArray competitors = competition.optJSONArray("competitors");
            if (competitors != null) {
                for (int i = 0; i < competitors.length(); i++) {
                    JSONObject competitor = competitors.optJSONObject(i);
                    if (competitor == null) continue;
                    JSONObject team = competitor.optJSONObject("team");
                    if (team == null) continue;
                    String side = competitor.optString("homeAway", "");
                    String name = team.optString("displayName", team.optString("name", ""));
                    String logo = logoFor(team);
                    String score = scoreFor(competitor);
                    if ("home".equals(side)) {
                        if (!name.isEmpty()) detail.match.home = name;
                        if (!logo.isEmpty()) detail.match.homeLogo = logo;
                        detail.match.homeScore = score;
                    } else if ("away".equals(side)) {
                        if (!name.isEmpty()) detail.match.away = name;
                        if (!logo.isEmpty()) detail.match.awayLogo = logo;
                        detail.match.awayScore = score;
                    }
                }
            }
        }

        parseKeyEvents(json, detail);
        parseStats(json, detail);
        parseInfo(json, detail);
        parseLineups(json, detail);
        return detail;
    }

    private static void parseKeyEvents(JSONObject json, Detail detail) {
        JSONArray keyEvents = json.optJSONArray("keyEvents");
        if (keyEvents == null) return;
        for (int i = 0; i < keyEvents.length(); i++) {
            JSONObject event = keyEvents.optJSONObject(i);
            if (event == null) continue;
            JSONObject type = event.optJSONObject("type");
            String typeKey = type == null ? "" : type.optString("type", "");
            boolean scoring = event.optBoolean("scoringPlay", false);
            boolean interesting = scoring || typeKey.contains("card")
                    || "substitution".equals(typeKey) || typeKey.contains("goal")
                    || typeKey.contains("penalty");
            if (!interesting) continue;
            String text = event.optString("text", event.optString("shortText", ""));
            if (text.isEmpty()) continue;
            EventLine line = new EventLine();
            JSONObject clock = event.optJSONObject("clock");
            line.clock = clock == null ? "" : clock.optString("displayValue", "");
            line.text = text;
            line.type = type == null ? "" : type.optString("text", typeKey);
            detail.events.add(line);
        }
    }

    private static void parseStats(JSONObject json, Detail detail) {
        JSONObject boxscore = json.optJSONObject("boxscore");
        JSONArray teams = boxscore == null ? null : boxscore.optJSONArray("teams");
        if (teams == null || teams.length() < 2) return;

        JSONObject first = teams.optJSONObject(0);
        JSONObject second = teams.optJSONObject(1);
        if (first == null || second == null) return;
        JSONObject firstTeam = first.optJSONObject("team");
        boolean firstIsHome = firstTeam != null
                && firstTeam.optString("displayName", "").equals(detail.match.home);
        JSONObject home = firstIsHome ? first : second;
        JSONObject away = firstIsHome ? second : first;

        Map<String, String> homeStats = statsMap(home);
        Map<String, String> awayStats = statsMap(away);
        String[][] order = {
                {"possessionPct", "Possession"},
                {"possession", "Possession"},
                {"totalShots", "Shots"},
                {"shotsSummary", "Shots"},
                {"shotsOnTarget", "On target"},
                {"foulsCommitted", "Fouls"},
                {"wonCorners", "Corners"},
                {"corners", "Corners"},
                {"offsides", "Offsides"},
                {"yellowCards", "Yellow cards"},
                {"redCards", "Red cards"},
                {"saves", "Saves"},
                {"totalPasses", "Passes"},
                {"passPct", "Pass accuracy"},
                {"passingAccuracy", "Pass accuracy"}
        };
        List<String> seen = new ArrayList<>();
        for (String[] entry : order) {
            if (seen.contains(entry[0])) continue;
            String h = homeStats.get(entry[0]);
            String a = awayStats.get(entry[0]);
            if ((h == null || h.isEmpty()) && (a == null || a.isEmpty())) continue;
            seen.add(entry[0]);
            StatLine line = new StatLine();
            line.name = entry[1];
            line.home = formatStat(entry[0], h);
            line.away = formatStat(entry[0], a);
            detail.stats.add(line);
        }
    }

    private static Map<String, String> statsMap(JSONObject teamObject) {
        Map<String, String> map = new LinkedHashMap<>();
        JSONArray stats = teamObject == null ? null : teamObject.optJSONArray("statistics");
        if (stats == null) return map;
        for (int i = 0; i < stats.length(); i++) {
            JSONObject stat = stats.optJSONObject(i);
            if (stat == null) continue;
            String name = stat.optString("name", "");
            if (!name.isEmpty()) map.put(name, stat.optString("displayValue", ""));
        }
        return map;
    }

    private static String formatStat(String key, String value) {
        if (value == null || value.isEmpty()) return "-";
        if ("possessionPct".equals(key) && !value.contains("%")) return value + "%";
        if ("passPct".equals(key)) {
            try {
                double fraction = Double.parseDouble(value);
                return Math.round(fraction * 100) + "%";
            } catch (Exception ignored) {}
        }
        return value;
    }

    private static void parseInfo(JSONObject json, Detail detail) {
        if (!detail.match.league.isEmpty()) {
            detail.info.add(new String[]{"Competition", detail.match.league});
        }
        JSONObject gameInfo = json.optJSONObject("gameInfo");
        if (gameInfo != null) {
            JSONObject venue = gameInfo.optJSONObject("venue");
            String venueName = venue == null ? "" : venue.optString("fullName", "");
            if (!venueName.isEmpty()) detail.info.add(new String[]{"Venue", venueName});
            String attendance = gameInfo.optString("attendance", "");
            if (!attendance.isEmpty()) detail.info.add(new String[]{"Attendance", attendance});
        }
        List<String> tv = new ArrayList<>();
        JSONArray broadcasts = json.optJSONArray("broadcasts");
        if (broadcasts != null) {
            for (int i = 0; i < broadcasts.length(); i++) {
                JSONObject broadcast = broadcasts.optJSONObject(i);
                if (broadcast == null) continue;
                JSONObject media = broadcast.optJSONObject("media");
                if (media != null) {
                    String name = media.optString("name", "");
                    if (!name.isEmpty() && !tv.contains(name)) tv.add(name);
                }
                JSONArray names = broadcast.optJSONArray("names");
                if (names != null) {
                    for (int j = 0; j < names.length(); j++) {
                        String name = names.optString(j, "");
                        if (!name.isEmpty() && !tv.contains(name)) tv.add(name);
                    }
                }
            }
        }
        if (!tv.isEmpty()) detail.info.add(new String[]{"TV (US)", join(tv, ", ")});
        if (!detail.match.kickoff.isEmpty()) {
            detail.info.add(new String[]{"Kickoff", detail.match.kickoff});
        }
    }

    private static void parseLineups(JSONObject json, Detail detail) {
        JSONArray rosters = json.optJSONArray("rosters");
        if (rosters == null) return;
        for (int i = 0; i < rosters.length(); i++) {
            JSONObject roster = rosters.optJSONObject(i);
            if (roster == null) continue;
            JSONObject team = roster.optJSONObject("team");
            LineupTeam lineup = new LineupTeam();
            lineup.team = team == null ? "" : team.optString("displayName", "");
            JSONArray players = roster.optJSONArray("roster");
            if (players == null) continue;
            for (int j = 0; j < players.length(); j++) {
                JSONObject entry = players.optJSONObject(j);
                if (entry == null) continue;
                JSONObject athlete = entry.optJSONObject("athlete");
                if (athlete == null) continue;
                LineupPlayer player = new LineupPlayer();
                player.name = athlete.optString("displayName", athlete.optString("shortName", ""));
                player.number = entry.optString("jersey", "");
                JSONObject position = athlete.optJSONObject("position");
                player.position = position == null ? "" : position.optString("abbreviation", "");
                player.starter = entry.optBoolean("starter", false);
                if (player.name.isEmpty()) continue;
                if (player.starter) lineup.starters.add(player); else lineup.subs.add(player);
            }
            if (!lineup.starters.isEmpty() || !lineup.subs.isEmpty()) detail.lineups.add(lineup);
        }
    }

    private static String stat(JSONObject entry, String name) {
        JSONArray stats = entry == null ? null : entry.optJSONArray("stats");
        if (stats == null) return "";
        for (int i = 0; i < stats.length(); i++) {
            JSONObject stat = stats.optJSONObject(i);
            if (stat != null && name.equals(stat.optString("name", ""))) {
                return stat.optString("displayValue", "");
            }
        }
        return "";
    }

    private static String scoreFor(JSONObject competitor) {
        Object score = competitor.opt("score");
        if (score instanceof JSONObject) {
            JSONObject object = (JSONObject) score;
            String display = object.optString("displayValue", "");
            if (!display.isEmpty()) return display;
            return object.optString("value", "0");
        }
        return score == null ? "0" : String.valueOf(score);
    }

    private static String logoFor(JSONObject team) {
        String logo = team.optString("logo", "");
        if (!logo.isEmpty()) return logo;
        JSONArray logos = team.optJSONArray("logos");
        if (logos != null) {
            for (int i = 0; i < logos.length(); i++) {
                JSONObject item = logos.optJSONObject(i);
                String href = item == null ? "" : item.optString("href", "");
                if (!href.isEmpty()) return href;
            }
        }
        return "";
    }

    public static String formatDate(String iso) {
        if (iso == null || iso.isEmpty()) return "";
        String[] patterns = {"yyyy-MM-dd'T'HH:mm'Z'", "yyyy-MM-dd'T'HH:mm:ss'Z'"};
        for (String pattern : patterns) {
            try {
                SimpleDateFormat parser = new SimpleDateFormat(pattern, Locale.US);
                parser.setTimeZone(TimeZone.getTimeZone("UTC"));
                Date date = parser.parse(iso);
                if (date != null) {
                    SimpleDateFormat out = new SimpleDateFormat("EEE d MMM, HH:mm", Locale.US);
                    return out.format(date);
                }
            } catch (Exception ignored) {}
        }
        return iso;
    }

    private static String join(List<String> values, String separator) {
        StringBuilder out = new StringBuilder();
        for (String value : values) {
            if (out.length() > 0) out.append(separator);
            out.append(value);
        }
        return out.toString();
    }
}
