#include "AnimationDB.h"
#include "Config.h"
#include "JsonUtil.h"
#include "WebUI_Log.h"
#include "Profiler.h"

#include <Windows.h>
#include <sqlite3.h>

#include <algorithm>
#include <cctype>
#include <fstream>
#include <functional>
#include <memory>
#include <random>
#include <sstream>

namespace AnimationDB
{
    namespace
    {
        std::recursive_mutex g_mutex;
        sqlite3* g_db = nullptr;
        std::int64_t g_sync_gen = 0;
        bool g_force_rebuild = false;
        int g_sync_collisions = 0;
        int g_sync_upsert_failures = 0;
        // Walk rows waiting for the next transaction (QueueSyncRow). BeginSync clears it. Guarded by g_mutex.
        std::vector<nlohmann::json> g_sync_pending;
        std::unordered_map<std::string, AnimRow> g_rows;
        std::unordered_map<std::string, std::unordered_set<std::string>> g_tag_to_regs;
        /// Favorited registries (lowercase). Own table so animation resyncs never wipe it. Guarded by g_mutex.
        std::unordered_set<std::string> g_favorites;
        /// play_counts table (registry lowercase → plays). Own table like favorites. Guarded by g_mutex.
        std::unordered_map<std::string, int> g_play_counts;
        /// anim_enabled table: user enable toggles for SLAL rows (registry → 0/1). Guarded by g_mutex.
        std::unordered_map<std::string, int> g_anim_enabled;
        /// GetPlayback parse cache; cleared by ReplaceRegistryRows / DropRowsExceptSource. Guarded by g_mutex.
        std::unordered_map<std::string, PlaybackData> g_playback_cache;

        /// tag → its cluster's members (incl. itself). [0] = strict, [1] = broad. Guarded by g_mutex.
        using SynonymMap = std::unordered_map<std::string, std::shared_ptr<const std::vector<std::string>>>;
        SynonymMap g_syn[2];
        std::unordered_map<std::string, SceneSettingFilter> g_scene_filters; // scenes/<name>.json as written; under g_mutex
        /// sex_tags.json: any of these on a row derives the "sexual" tag. Guarded by g_mutex.
        std::unordered_set<std::string> g_sex_tags;
        constexpr const char* kSexualTag = "sexual";
        /// restraint_tags.json: any of these on a row (or a whole word of its name / registry) derives the
        /// "restrained" tag (the animation row's bound word). Not "bound" itself: worn-device tags, which include
        /// "bound", must match literally. Guarded by g_mutex.
        std::unordered_set<std::string> g_restraint_tags;
        constexpr const char* kRestrainedTag = "restrained";
        /// rape_tags.json: any of these on a row derives the "rape" tag (the animation row's rape word, set by a
        /// victim). Guarded by g_mutex.
        std::unordered_set<std::string> g_rape_tags;
        constexpr const char* kRapeTag = "rape";
        /// necro_tags.json: any of these on a row (or a whole word of its name / registry) derives the "necro" tag
        /// (the animation row's necro word; queries for a cast with nobody dead suppress it, SuppressUnlessDead).
        /// Guarded by g_mutex.
        std::unordered_set<std::string> g_necro_tags;
        constexpr const char* kNecroTag = "necro";
        /// cuddle_tags.json: any of these on a row (or a whole word of its name / registry) derives the "cuddle"
        /// tag (the animation row's cuddle word; spooning / snuggle packs often skip "cuddle"). Never "hug": the
        /// hug idle keys on it. Guarded by g_mutex.
        std::unordered_set<std::string> g_cuddle_tags;
        constexpr const char* kCuddleTag = "cuddle";
        /// loving_tags.json: any of these on a row (or a whole word of its name / registry) derives the "loving"
        /// tag (the animation row's loving word; SexLab built-ins tag "Loving", others romance / romantic /
        /// sensual). Guarded by g_mutex.
        std::unordered_set<std::string> g_loving_tags;
        constexpr const char* kLovingTag = "loving";

        /// Lowercase words of an animation name / registry: split at non-letters and at a lower→upper case
        /// change ("FB_NecroFemDomCow" → fb, necro, fem, dom, cow).
        void NameWords(const std::string& s, std::vector<std::string>& out)
        {
            std::string cur;
            char prev = 0;
            for (const char c : s) {
                const auto uc = static_cast<unsigned char>(c);
                if (!std::isalpha(uc)) {
                    if (!cur.empty())
                        out.push_back(std::move(cur));
                    cur.clear();
                } else {
                    if (std::isupper(uc) && prev && std::islower(static_cast<unsigned char>(prev)) && !cur.empty()) {
                        out.push_back(std::move(cur));
                        cur.clear();
                    }
                    cur.push_back(static_cast<char>(std::tolower(uc)));
                }
                prev = c;
            }
            if (!cur.empty())
                out.push_back(std::move(cur));
        }

        /// Appends derived when the row carries any source tag, or (by_name) when a whole word of its name or
        /// registry is one: SLAL packs often name the act without tagging it (2026-11-07: FB_NecroFemDomCow has no
        /// necro tag, FB_BoundFemCowGirl no bound tag). Additive only.
        bool ApplyDerivedTagLocked(AnimRow& row, const std::unordered_set<std::string>& sources, const char* derived,
            bool by_name = false)
        {
            if (sources.empty())
                return false;
            bool has_source = false;
            for (const auto& tag : row.tags) {
                if (tag == derived)
                    return false;
                if (sources.contains(tag))
                    has_source = true;
            }
            if (!has_source && by_name) {
                std::vector<std::string> words;
                NameWords(row.name, words);
                NameWords(row.registry, words);
                has_source = std::any_of(words.begin(), words.end(),
                    [&](const std::string& w) { return sources.contains(w); });
            }
            if (has_source)
                row.tags.emplace_back(derived);
            return has_source;
        }

        bool ApplyDerivedTagsLocked(AnimRow& row)
        {
            const bool sexual = ApplyDerivedTagLocked(row, g_sex_tags, kSexualTag);
            const bool restrained = ApplyDerivedTagLocked(row, g_restraint_tags, kRestrainedTag, true);
            const bool rape = ApplyDerivedTagLocked(row, g_rape_tags, kRapeTag);
            const bool necro = ApplyDerivedTagLocked(row, g_necro_tags, kNecroTag, true);
            const bool cuddle = ApplyDerivedTagLocked(row, g_cuddle_tags, kCuddleTag, true);
            const bool loving = ApplyDerivedTagLocked(row, g_loving_tags, kLovingTag, true);
            return sexual || restrained || rape || necro || cuddle || loving;
        }

        const SynonymMap* SynonymMapFor(SynonymMode mode)
        {
            switch (mode) {
            case SynonymMode::Strict:
                return &g_syn[0];
            case SynonymMode::Broad:
                return &g_syn[1];
            default:
                return nullptr;
            }
        }

        std::string JsonDump(const nlohmann::json& j)
        {
            return SafeDump(j);
        }

        nlohmann::json VecIntToJson(const std::vector<int>& v)
        {
            return nlohmann::json(v);
        }

        nlohmann::json VecStrToJson(const std::vector<std::string>& v)
        {
            return nlohmann::json(v);
        }

        std::vector<int> JsonToVecInt(const nlohmann::json& j)
        {
            std::vector<int> out;
            if (!j.is_array())
                return out;
            for (const auto& el : j) {
                if (el.is_number_integer())
                    out.push_back(el.get<int>());
                else if (el.is_number())
                    out.push_back(static_cast<int>(el.get<double>()));
            }
            return out;
        }

        std::vector<std::string> JsonToVecStr(const nlohmann::json& j)
        {
            std::vector<std::string> out;
            if (!j.is_array())
                return out;
            for (const auto& el : j) {
                if (el.is_string())
                    out.push_back(ToLower(el.get<std::string>()));
            }
            return out;
        }

        std::string TagsCsv(const std::vector<std::string>& tags)
        {
            std::ostringstream oss;
            for (size_t i = 0; i < tags.size(); ++i) {
                if (i)
                    oss << ',';
                oss << tags[i];
            }
            return oss.str();
        }

        std::vector<std::string> SplitCsv(const std::string& csv)
        {
            std::vector<std::string> out;
            std::string cur;
            auto flush = [&]() {
                // trim
                size_t b = 0;
                while (b < cur.size() && (cur[b] == ' ' || cur[b] == '\t'))
                    ++b;
                size_t e = cur.size();
                while (e > b && (cur[e - 1] == ' ' || cur[e - 1] == '\t'))
                    --e;
                if (e > b)
                    out.push_back(ToLower(cur.substr(b, e - b)));
                cur.clear();
            };
            for (char c : csv) {
                if (c == ',')
                    flush();
                else
                    cur.push_back(c);
            }
            flush();
            return out;
        }

        bool Exec(const char* sql)
        {
            char* err = nullptr;
            if (sqlite3_exec(g_db, sql, nullptr, nullptr, &err) != SQLITE_OK) {
                webui_log::error("AnimationDB SQL: {}", err ? err : "unknown");
                sqlite3_free(err);
                return false;
            }
            return true;
        }

        bool TableHasColumn(const char* table, const char* column)
        {
            sqlite3_stmt* stmt = nullptr;
            std::string sql = std::string("PRAGMA table_info(") + table + ")";
            if (sqlite3_prepare_v2(g_db, sql.c_str(), -1, &stmt, nullptr) != SQLITE_OK)
                return false;
            bool found = false;
            while (sqlite3_step(stmt) == SQLITE_ROW) {
                const unsigned char* name = sqlite3_column_text(stmt, 1);
                if (name && _stricmp(reinterpret_cast<const char*>(name), column) == 0) {
                    found = true;
                    break;
                }
            }
            sqlite3_finalize(stmt);
            return found;
        }

        bool EnsureColumn(const char* table, const char* column, const char* type_sql)
        {
            if (TableHasColumn(table, column))
                return true;
            std::string sql = std::string("ALTER TABLE ") + table + " ADD COLUMN " + column + " " + type_sql;
            webui_log::info("AnimationDB: adding column {}.{}", table, column);
            return Exec(sql.c_str());
        }

        bool MigrateSchema()
        {
            const char* ddl = R"SQL(
CREATE TABLE IF NOT EXISTS animations (
  registry TEXT PRIMARY KEY,
  name TEXT,
  enabled INTEGER,
  source INTEGER,
  position_count INTEGER,
  stage_count INTEGER,
  males INTEGER,
  females INTEGER,
  male_creatures INTEGER,
  female_creatures INTEGER,
  has_creature INTEGER,
  race_type TEXT,
  pos_genders TEXT,
  pos_race_keys TEXT,
  tags TEXT,
  pos_no_orgasm TEXT,
  pos_speaking_modifiers TEXT,
  stage_descriptions TEXT,
  stage_has_description TEXT,
  sync_gen INTEGER,
  pos_clothed TEXT,
  stage_speaking TEXT,
  stage_clothed TEXT,
  stage_tags TEXT,
  transitions TEXT,
  file_tags TEXT,
  creator TEXT,
  pos_any_sex TEXT,
  anim_file TEXT
);
CREATE TABLE IF NOT EXISTS animation_tags (
  registry TEXT,
  tag TEXT,
  PRIMARY KEY (registry, tag)
);
CREATE TABLE IF NOT EXISTS meta (
  key TEXT PRIMARY KEY,
  value TEXT
);
CREATE TABLE IF NOT EXISTS favorites (
  registry TEXT PRIMARY KEY
);
CREATE TABLE IF NOT EXISTS play_counts (
  registry TEXT PRIMARY KEY,
  count INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS idx_anim_tags_tag ON animation_tags(tag);
CREATE TABLE IF NOT EXISTS anim_playback (
  registry TEXT PRIMARY KEY,
  slal_id TEXT,
  pack TEXT,
  src_json TEXT,
  playback TEXT,
  missing_fnis INTEGER,
  missing_hkx INTEGER
);
CREATE TABLE IF NOT EXISTS playback_sources (
  path TEXT PRIMARY KEY,
  stamp TEXT
);
CREATE TABLE IF NOT EXISTS anim_enabled (
  registry TEXT PRIMARY KEY,
  enabled INTEGER
);
)SQL";
            if (!Exec(ddl))
                return false;
            // Older DBs created before 3.0 columns — add if missing.
            if (!EnsureColumn("animations", "pos_clothed", "TEXT"))
                return false;
            if (!EnsureColumn("animations", "stage_speaking", "TEXT"))
                return false;
            if (!EnsureColumn("animations", "stage_clothed", "TEXT"))
                return false;
            if (!EnsureColumn("animations", "stage_tags", "TEXT"))
                return false;
            if (!EnsureColumn("animations", "transitions", "TEXT"))
                return false;
            if (!EnsureColumn("animations", "file_tags", "TEXT"))
                return false;
            if (!EnsureColumn("animations", "creator", "TEXT"))
                return false;
            if (!EnsureColumn("animations", "pos_any_sex", "TEXT"))
                return false;
            if (!EnsureColumn("animations", "anim_file", "TEXT"))
                return false;
            return true;
        }

        std::string JoinCsv(const std::vector<std::string>& parts)
        {
            std::ostringstream oss;
            for (size_t i = 0; i < parts.size(); ++i) {
                if (i)
                    oss << ',';
                oss << parts[i];
            }
            return oss.str();
        }

        /// Parse speaking_modifiers: nested token arrays OR legacy flat CSV/string per actor.
        /// Returns nullopt if value is not a usable array.
        std::optional<std::vector<std::string>> ParseSpeakingModifiersValue(const nlohmann::json& v)
        {
            if (!v.is_array())
                return std::nullopt;
            std::vector<std::string> out;
            out.reserve(v.size());
            for (const auto& el : v) {
                if (el.is_array()) {
                    std::vector<std::string> tokens;
                    for (const auto& t : el) {
                        if (t.is_string()) {
                            auto s = t.get<std::string>();
                            if (!s.empty())
                                tokens.push_back(s);
                        }
                    }
                    out.push_back(JoinCsv(tokens));
                } else if (el.is_string()) {
                    // Legacy flat CSV or single token string — keep as CSV (trim empties via SplitCsv join)
                    out.push_back(JoinCsv(SplitCsv(el.get<std::string>())));
                } else if (el.is_null()) {
                    out.push_back("");
                } else {
                    out.push_back("");
                }
            }
            return out;
        }

        nlohmann::json SpeakingCsvToNestedJson(const std::vector<std::string>& csv_per_pos)
        {
            nlohmann::json arr = nlohmann::json::array();
            for (const auto& csv : csv_per_pos) {
                nlohmann::json tokens = nlohmann::json::array();
                for (const auto& t : SplitCsv(csv))
                    tokens.push_back(t);
                arr.push_back(tokens);
            }
            return arr;
        }

        /// Lowercase object keys; false on case-only key conflict.
        bool LowerKeyObject(const nlohmann::json& in, nlohmann::json& out, const std::string& ctx)
        {
            out = nlohmann::json::object();
            if (!in.is_object())
                return false;
            for (auto it = in.begin(); it != in.end(); ++it) {
                std::string lk = ToLower(it.key());
                if (out.contains(lk)) {
                    webui_log::error("AnimationDB: fatal case-conflicting keys in {} (key '{}')", ctx,
                        it.key());
                    return false;
                }
                out[lk] = it.value();
            }
            return true;
        }

        bool ParseStageKey(const std::string& key_l, int& stage_out)
        {
            // Accept "stage 1", "stage1", "stage 01" after lowercasing.
            if (key_l.rfind("stage", 0) != 0)
                return false;
            size_t i = 5;
            while (i < key_l.size() && (key_l[i] == ' ' || key_l[i] == '_' || key_l[i] == '\t'))
                ++i;
            if (i >= key_l.size() || !std::isdigit(static_cast<unsigned char>(key_l[i])))
                return false;
            try {
                stage_out = std::stoi(key_l.substr(i));
            } catch (...) {
                return false;
            }
            return stage_out >= 1;
        }

        nlohmann::json StageSpeakingToJson(const std::unordered_map<int, std::vector<std::string>>& m)
        {
            nlohmann::json o = nlohmann::json::object();
            for (const auto& [k, v] : m)
                o[std::to_string(k)] = v;
            return o;
        }

        nlohmann::json StageClothedToJson(const std::unordered_map<int, std::vector<int>>& m)
        {
            nlohmann::json o = nlohmann::json::object();
            for (const auto& [k, v] : m)
                o[std::to_string(k)] = v;
            return o;
        }

        nlohmann::json StageTagsToJson(const std::unordered_map<int, std::vector<std::string>>& m)
        {
            nlohmann::json o = nlohmann::json::object();
            for (const auto& [k, v] : m)
                o[std::to_string(k)] = v;
            return o;
        }

        void JsonToStageSpeaking(const nlohmann::json& j,
            std::unordered_map<int, std::vector<std::string>>& out)
        {
            out.clear();
            if (!j.is_object())
                return;
            for (auto it = j.begin(); it != j.end(); ++it) {
                try {
                    int stage = std::stoi(it.key());
                    if (it.value().is_array())
                        out[stage] = JsonToVecStr(it.value());
                } catch (...) {
                }
            }
        }

        void JsonToStageClothed(const nlohmann::json& j, std::unordered_map<int, std::vector<int>>& out)
        {
            out.clear();
            if (!j.is_object())
                return;
            for (auto it = j.begin(); it != j.end(); ++it) {
                try {
                    int stage = std::stoi(it.key());
                    if (it.value().is_array())
                        out[stage] = JsonToVecInt(it.value());
                } catch (...) {
                }
            }
        }

        void JsonToStageTags(const nlohmann::json& j, std::unordered_map<int, std::vector<std::string>>& out)
        {
            out.clear();
            if (!j.is_object())
                return;
            for (auto it = j.begin(); it != j.end(); ++it) {
                try {
                    int stage = std::stoi(it.key());
                    if (it.value().is_array())
                        out[stage] = JsonToVecStr(it.value());
                } catch (...) {
                }
            }
        }

        void RebuildTagIndexLocked()
        {
            g_tag_to_regs.clear();
            for (const auto& [reg, row] : g_rows) {
                for (const auto& tag : row.tags)
                    g_tag_to_regs[tag].insert(reg);
            }
        }

        void LoadAllRowsLocked()
        {
            g_rows.clear();
            sqlite3_stmt* stmt = nullptr;
            const char* sql =
                "SELECT registry,name,enabled,source,position_count,stage_count,males,females,"
                "male_creatures,female_creatures,has_creature,race_type,pos_genders,pos_race_keys,"
                "tags,pos_no_orgasm,pos_speaking_modifiers,stage_descriptions,stage_has_description,sync_gen,"
                "pos_clothed,stage_speaking,stage_clothed,stage_tags,transitions,file_tags,creator,pos_any_sex,anim_file "
                "FROM animations";
            if (sqlite3_prepare_v2(g_db, sql, -1, &stmt, nullptr) != SQLITE_OK)
                return;
            while (sqlite3_step(stmt) == SQLITE_ROW) {
                AnimRow row;
                auto col = [&](int i) -> std::string {
                    const unsigned char* t = sqlite3_column_text(stmt, i);
                    return t ? reinterpret_cast<const char*>(t) : "";
                };
                row.registry = col(0);
                row.name = col(1);
                row.enabled = sqlite3_column_int(stmt, 2);
                row.source = sqlite3_column_int(stmt, 3);
                row.position_count = sqlite3_column_int(stmt, 4);
                row.stage_count = sqlite3_column_int(stmt, 5);
                row.males = sqlite3_column_int(stmt, 6);
                row.females = sqlite3_column_int(stmt, 7);
                row.male_creatures = sqlite3_column_int(stmt, 8);
                row.female_creatures = sqlite3_column_int(stmt, 9);
                row.has_creature = sqlite3_column_int(stmt, 10);
                row.race_type = col(11);
                try {
                    row.pos_genders = JsonToVecInt(nlohmann::json::parse(col(12).empty() ? "[]" : col(12)));
                    row.pos_race_keys = JsonToVecStr(nlohmann::json::parse(col(13).empty() ? "[]" : col(13)));
                } catch (...) {
                }
                row.tags = SplitCsv(col(14));
                try {
                    row.pos_no_orgasm = JsonToVecInt(nlohmann::json::parse(col(15).empty() ? "[]" : col(15)));
                    row.pos_speaking_modifiers = JsonToVecStr(nlohmann::json::parse(col(16).empty() ? "[]" : col(16)));
                    auto sd = nlohmann::json::parse(col(17).empty() ? "{}" : col(17));
                    if (sd.is_object()) {
                        for (auto it = sd.begin(); it != sd.end(); ++it) {
                            if (it.value().is_string()) {
                                try {
                                    row.stage_descriptions[std::stoi(it.key())] = it.value().get<std::string>();
                                } catch (...) {
                                }
                            }
                        }
                    }
                    row.stage_has_description =
                        JsonToVecInt(nlohmann::json::parse(col(18).empty() ? "[]" : col(18)));
                } catch (...) {
                }
                row.sync_gen = sqlite3_column_int64(stmt, 19);
                try {
                    row.pos_clothed = JsonToVecInt(nlohmann::json::parse(col(20).empty() ? "[]" : col(20)));
                    JsonToStageSpeaking(nlohmann::json::parse(col(21).empty() ? "{}" : col(21)), row.stage_speaking);
                    JsonToStageClothed(nlohmann::json::parse(col(22).empty() ? "{}" : col(22)), row.stage_clothed);
                    JsonToStageTags(nlohmann::json::parse(col(23).empty() ? "{}" : col(23)), row.stage_tags);
                    auto tr = nlohmann::json::parse(col(24).empty() ? "{}" : col(24));
                    row.transitions = tr.is_object() ? tr : nlohmann::json::object();
                    row.file_tags = JsonToVecStr(nlohmann::json::parse(col(25).empty() ? "[]" : col(25)));
                } catch (...) {
                }
                row.creator = col(26);
                try {
                    row.pos_any_sex = JsonToVecInt(nlohmann::json::parse(col(27).empty() ? "[]" : col(27)));
                } catch (...) {
                }
                row.anim_file = col(28);
                g_rows[row.registry] = std::move(row);
            }
            sqlite3_finalize(stmt);
            RebuildTagIndexLocked();

            g_favorites.clear();
            sqlite3_stmt* fstmt = nullptr;
            if (sqlite3_prepare_v2(g_db, "SELECT registry FROM favorites", -1, &fstmt, nullptr) == SQLITE_OK) {
                while (sqlite3_step(fstmt) == SQLITE_ROW) {
                    const unsigned char* t = sqlite3_column_text(fstmt, 0);
                    if (t)
                        g_favorites.insert(reinterpret_cast<const char*>(t));
                }
                sqlite3_finalize(fstmt);
            }

            g_play_counts.clear();
            sqlite3_stmt* pstmt = nullptr;
            if (sqlite3_prepare_v2(g_db, "SELECT registry,count FROM play_counts", -1, &pstmt, nullptr) ==
                SQLITE_OK) {
                while (sqlite3_step(pstmt) == SQLITE_ROW) {
                    const unsigned char* t = sqlite3_column_text(pstmt, 0);
                    if (t)
                        g_play_counts[reinterpret_cast<const char*>(t)] = sqlite3_column_int(pstmt, 1);
                }
                sqlite3_finalize(pstmt);
            }

            g_anim_enabled.clear();
            sqlite3_stmt* estmt = nullptr;
            if (sqlite3_prepare_v2(g_db, "SELECT registry,enabled FROM anim_enabled", -1, &estmt, nullptr) ==
                SQLITE_OK) {
                while (sqlite3_step(estmt) == SQLITE_ROW) {
                    const unsigned char* t = sqlite3_column_text(estmt, 0);
                    if (t)
                        g_anim_enabled[reinterpret_cast<const char*>(t)] = sqlite3_column_int(estmt, 1);
                }
                sqlite3_finalize(estmt);
            }
        }

        void UpsertRowLocked(const AnimRow& row)
        {
            sqlite3_stmt* stmt = nullptr;
            const char* sql =
                "INSERT INTO animations(registry,name,enabled,source,position_count,stage_count,males,females,"
                "male_creatures,female_creatures,has_creature,race_type,pos_genders,pos_race_keys,tags,"
                "pos_no_orgasm,pos_speaking_modifiers,stage_descriptions,stage_has_description,sync_gen,"
                "pos_clothed,stage_speaking,stage_clothed,stage_tags,transitions,file_tags,creator,pos_any_sex,anim_file) "
                "VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?) "
                "ON CONFLICT(registry) DO UPDATE SET "
                "name=excluded.name,enabled=excluded.enabled,source=excluded.source,"
                "position_count=excluded.position_count,stage_count=excluded.stage_count,"
                "males=excluded.males,females=excluded.females,male_creatures=excluded.male_creatures,"
                "female_creatures=excluded.female_creatures,has_creature=excluded.has_creature,"
                "race_type=excluded.race_type,pos_genders=excluded.pos_genders,"
                "pos_race_keys=excluded.pos_race_keys,tags=excluded.tags,"
                "pos_no_orgasm=excluded.pos_no_orgasm,pos_speaking_modifiers=excluded.pos_speaking_modifiers,"
                "stage_descriptions=excluded.stage_descriptions,"
                "stage_has_description=excluded.stage_has_description,sync_gen=excluded.sync_gen,"
                "pos_clothed=excluded.pos_clothed,stage_speaking=excluded.stage_speaking,"
                "stage_clothed=excluded.stage_clothed,stage_tags=excluded.stage_tags,"
                "transitions=excluded.transitions,file_tags=excluded.file_tags,creator=excluded.creator,"
                "pos_any_sex=excluded.pos_any_sex,anim_file=excluded.anim_file";
            if (sqlite3_prepare_v2(g_db, sql, -1, &stmt, nullptr) != SQLITE_OK) {
                ++g_sync_upsert_failures;
                webui_log::warn("AnimationDB: upsert prepare failed for '{}': {}", row.registry,
                    sqlite3_errmsg(g_db));
                return;
            }

            nlohmann::json stage_desc = nlohmann::json::object();
            for (const auto& [k, v] : row.stage_descriptions)
                stage_desc[std::to_string(k)] = v;

            int i = 1;
            auto bind_text = [&](const std::string& s) {
                sqlite3_bind_text(stmt, i++, s.c_str(), -1, SQLITE_TRANSIENT);
            };
            bind_text(row.registry);
            bind_text(row.name);
            sqlite3_bind_int(stmt, i++, row.enabled);
            sqlite3_bind_int(stmt, i++, row.source);
            sqlite3_bind_int(stmt, i++, row.position_count);
            sqlite3_bind_int(stmt, i++, row.stage_count);
            sqlite3_bind_int(stmt, i++, row.males);
            sqlite3_bind_int(stmt, i++, row.females);
            sqlite3_bind_int(stmt, i++, row.male_creatures);
            sqlite3_bind_int(stmt, i++, row.female_creatures);
            sqlite3_bind_int(stmt, i++, row.has_creature);
            bind_text(row.race_type);
            bind_text(JsonDump(VecIntToJson(row.pos_genders)));
            bind_text(JsonDump(VecStrToJson(row.pos_race_keys)));
            bind_text(TagsCsv(row.tags));
            bind_text(JsonDump(VecIntToJson(row.pos_no_orgasm)));
            bind_text(JsonDump(VecStrToJson(row.pos_speaking_modifiers)));
            bind_text(JsonDump(stage_desc));
            bind_text(JsonDump(VecIntToJson(row.stage_has_description)));
            sqlite3_bind_int64(stmt, i++, row.sync_gen);
            bind_text(JsonDump(VecIntToJson(row.pos_clothed)));
            bind_text(JsonDump(StageSpeakingToJson(row.stage_speaking)));
            bind_text(JsonDump(StageClothedToJson(row.stage_clothed)));
            bind_text(JsonDump(StageTagsToJson(row.stage_tags)));
            bind_text(JsonDump(row.transitions.is_object() ? row.transitions : nlohmann::json::object()));
            bind_text(JsonDump(VecStrToJson(row.file_tags)));
            bind_text(row.creator);
            bind_text(JsonDump(VecIntToJson(row.pos_any_sex)));
            bind_text(row.anim_file);
            if (sqlite3_step(stmt) != SQLITE_DONE) {
                ++g_sync_upsert_failures;
                webui_log::warn("AnimationDB: upsert failed for '{}': {}", row.registry, sqlite3_errmsg(g_db));
            }
            sqlite3_finalize(stmt);

            sqlite3_stmt* dstmt = nullptr;
            if (sqlite3_prepare_v2(g_db, "DELETE FROM animation_tags WHERE registry=?", -1, &dstmt, nullptr) ==
                SQLITE_OK) {
                sqlite3_bind_text(dstmt, 1, row.registry.c_str(), -1, SQLITE_TRANSIENT);
                sqlite3_step(dstmt);
                sqlite3_finalize(dstmt);
            }
            for (const auto& tag : row.tags) {
                sqlite3_stmt* tstmt = nullptr;
                if (sqlite3_prepare_v2(g_db, "INSERT OR IGNORE INTO animation_tags(registry,tag) VALUES(?,?)",
                        -1, &tstmt, nullptr) == SQLITE_OK) {
                    sqlite3_bind_text(tstmt, 1, row.registry.c_str(), -1, SQLITE_TRANSIENT);
                    sqlite3_bind_text(tstmt, 2, tag.c_str(), -1, SQLITE_TRANSIENT);
                    sqlite3_step(tstmt);
                    sqlite3_finalize(tstmt);
                }
            }
            g_rows[row.registry] = row;
        }

        /// Collect pack dirs: non-_local_ first, _local_ last (wins on conflict).
        std::vector<std::filesystem::path> AnimPackDirs(const std::filesystem::path& root)
        {
            std::vector<std::filesystem::path> packs;
            std::filesystem::path local_pack;
            for (const auto& ent : std::filesystem::directory_iterator(root)) {
                if (!ent.is_directory())
                    continue;
                auto name = ent.path().filename().string();
                if (name == "_local_")
                    local_pack = ent.path();
                else
                    packs.push_back(ent.path());
            }
            if (!local_pack.empty())
                packs.push_back(local_pack);
            return packs;
        }

        /// Find single winning path for fname across packs. Conflict → warn, last wins.
        std::optional<std::filesystem::path> ResolveAnimFilePath(
            const std::vector<std::filesystem::path>& packs, const std::string& fname,
            const std::string& registry)
        {
            std::vector<std::filesystem::path> hits;
            for (const auto& pack : packs) {
                auto path = pack / fname;
                if (std::filesystem::exists(path))
                    hits.push_back(path);
            }
            if (hits.empty())
                return std::nullopt;
            if (hits.size() > 1) {
                webui_log::warn(
                    "AnimationDB: anidata conflict for registry '{}' file '{}' ({} packs); using {}",
                    registry, fname, hits.size(), hits.back().string());
            }
            return hits.back();
        }

        void ApplyAnimJsonToRow(const nlohmann::json& raw, AnimRow& row,
            std::optional<std::vector<int>>& orgasm_override, std::vector<char>* speaking_from_file_out)
        {
            nlohmann::json info;
            if (!LowerKeyObject(raw, info, row.registry.empty() ? row.name : row.registry))
                return;

            if (!info.contains("version")) {
                webui_log::error("AnimationDB: anidata missing version for '{}' (treating as 3.0)",
                    row.registry.empty() ? row.name : row.registry);
            }

            if (info.contains("creator") && info["creator"].is_string())
                row.creator = info["creator"].get<std::string>();

            // Animation-level optional fields (present vs absent).
            std::optional<std::vector<std::string>> anim_speaking;
            std::optional<std::vector<int>> anim_clothed;
            std::optional<std::vector<std::string>> anim_tags;
            bool anim_speaking_present = false;
            bool anim_clothed_present = false;
            bool anim_tags_present = false;

            if (info.contains("orgasm_expected") && info["orgasm_expected"].is_array()) {
                auto ov = JsonToVecInt(info["orgasm_expected"]);
                if (static_cast<int>(ov.size()) == row.position_count)
                    orgasm_override = ov;
                else if (!ov.empty())
                    webui_log::warn(
                        "AnimationDB: orgasm_expected length {} != position_count {} for '{}'; ignoring",
                        ov.size(), row.position_count, row.registry);
            }

            if (info.contains("speaking_modifiers")) {
                anim_speaking = ParseSpeakingModifiersValue(info["speaking_modifiers"]);
                anim_speaking_present = anim_speaking.has_value();
                if (!anim_speaking_present)
                    webui_log::warn("AnimationDB: bad speaking_modifiers for '{}'", row.registry);
            }
            if (info.contains("clothed") && info["clothed"].is_array()) {
                anim_clothed = JsonToVecInt(info["clothed"]);
                anim_clothed_present = true;
            }
            if (info.contains("tags") && info["tags"].is_array()) {
                anim_tags = JsonToVecStr(info["tags"]);
                anim_tags_present = true;
                row.file_tags = *anim_tags;
            } else {
                row.file_tags.clear();
            }

            if (info.contains("transitions") && info["transitions"].is_object()) {
                nlohmann::json tr_out = nlohmann::json::object();
                for (auto it = info["transitions"].begin(); it != info["transitions"].end(); ++it) {
                    if (it.value().is_string())
                        tr_out[ToLower(it.key())] = it.value().get<std::string>();
                }
                row.transitions = std::move(tr_out);
            } else {
                row.transitions = nlohmann::json::object();
            }

            struct StageRaw {
                bool has_desc = false;
                std::string desc;
                bool has_speaking = false;
                std::vector<std::string> speaking;
                bool has_clothed = false;
                std::vector<int> clothed;
                bool has_tags = false;
                std::vector<std::string> tags;
            };
            std::unordered_map<int, StageRaw> stages;

            for (auto it = info.begin(); it != info.end(); ++it) {
                int stage = 0;
                if (!ParseStageKey(it.key(), stage))
                    continue;
                StageRaw raw_s;
                if (it.value().is_string()) {
                    raw_s.has_desc = true;
                    raw_s.desc = it.value().get<std::string>();
                } else if (it.value().is_object()) {
                    nlohmann::json st;
                    if (!LowerKeyObject(it.value(), st, row.registry + " stage " + std::to_string(stage)))
                        continue;
                    // Ignore per-stage version.
                    if (st.contains("description") && st["description"].is_string()) {
                        raw_s.has_desc = true;
                        raw_s.desc = st["description"].get<std::string>();
                    }
                    if (st.contains("speaking_modifiers")) {
                        auto sp = ParseSpeakingModifiersValue(st["speaking_modifiers"]);
                        if (sp) {
                            raw_s.has_speaking = true;
                            raw_s.speaking = *sp;
                        }
                    }
                    if (st.contains("clothed") && st["clothed"].is_array()) {
                        raw_s.has_clothed = true;
                        raw_s.clothed = JsonToVecInt(st["clothed"]);
                    }
                    if (st.contains("tags") && st["tags"].is_array()) {
                        raw_s.has_tags = true;
                        raw_s.tags = JsonToVecStr(st["tags"]);
                    }
                }
                stages[stage] = std::move(raw_s);
            }

            row.stage_descriptions.clear();
            row.stage_speaking.clear();
            row.stage_clothed.clear();
            row.stage_tags.clear();

            // Resolved carry state (animation-level seeds like stage 0).
            std::string last_desc;
            bool have_speaking = anim_speaking_present;
            std::vector<std::string> cur_speaking = anim_speaking_present ? *anim_speaking : std::vector<std::string>{};
            bool have_clothed = anim_clothed_present;
            std::vector<int> cur_clothed = anim_clothed_present ? *anim_clothed : std::vector<int>{};
            bool have_tags = anim_tags_present;
            std::vector<std::string> cur_tags = anim_tags_present ? *anim_tags : std::vector<std::string>{};

            const int npos = std::max(0, row.position_count);
            const int nstages = std::max(0, row.stage_count);

            for (int s = 1; s <= nstages; ++s) {
                auto sit = stages.find(s);
                if (sit != stages.end()) {
                    const StageRaw& r = sit->second;
                    // description: empty string = absent
                    if (r.has_desc && !r.desc.empty())
                        last_desc = r.desc;
                    if (r.has_speaking) {
                        have_speaking = true;
                        cur_speaking = r.speaking;
                    }
                    if (r.has_clothed) {
                        have_clothed = true;
                        cur_clothed = r.clothed;
                    }
                    if (r.has_tags) {
                        have_tags = true;
                        cur_tags = r.tags;
                    }
                }
                if (!last_desc.empty())
                    row.stage_descriptions[s] = last_desc;
                if (have_speaking)
                    row.stage_speaking[s] = cur_speaking;
                if (have_clothed)
                    row.stage_clothed[s] = cur_clothed;
                if (have_tags)
                    row.stage_tags[s] = cur_tags;
            }

            row.stage_has_description.assign(nstages, 0);
            for (int s = 1; s <= nstages; ++s) {
                auto it = row.stage_descriptions.find(s);
                if (it != row.stage_descriptions.end() && !it->second.empty())
                    row.stage_has_description[s - 1] = 1;
            }

            // pos_clothed: resolved stage 1 / anim / default 0
            row.pos_clothed.assign(npos, 0);
            if (have_clothed || (nstages >= 1 && row.stage_clothed.contains(1))) {
                const auto& src = (nstages >= 1 && row.stage_clothed.contains(1))
                                      ? row.stage_clothed[1]
                                      : cur_clothed;
                for (int i = 0; i < npos; ++i) {
                    if (i < static_cast<int>(src.size()))
                        row.pos_clothed[i] = src[static_cast<size_t>(i)] ? 1 : 0;
                    else
                        webui_log::warn(
                            "AnimationDB: clothed missing actor {} for '{}'; defaulting 0", i, row.registry);
                }
            }

            // Speaking CSV for Papyrus = resolved stage 1 / anim-level. Mark which actors
            // the file supplied (including empty ""). PushAnim fills the rest after orgasm.
            row.pos_speaking_modifiers.assign(npos, "");
            if (speaking_from_file_out)
                speaking_from_file_out->assign(static_cast<size_t>(npos), 0);

            bool speaking_resolved = have_speaking || (nstages >= 1 && row.stage_speaking.contains(1));
            std::vector<std::string> speak_src;
            if (nstages >= 1 && row.stage_speaking.contains(1))
                speak_src = row.stage_speaking[1];
            else if (have_speaking)
                speak_src = cur_speaking;

            if (speaking_resolved) {
                for (int i = 0; i < npos; ++i) {
                    if (i < static_cast<int>(speak_src.size())) {
                        row.pos_speaking_modifiers[static_cast<size_t>(i)] = speak_src[static_cast<size_t>(i)];
                        if (speaking_from_file_out)
                            (*speaking_from_file_out)[static_cast<size_t>(i)] = 1;
                    } else {
                        webui_log::warn(
                            "AnimationDB: speaking_modifiers missing actor {} for '{}'; will default", i,
                            row.registry);
                    }
                }
            }
        }

        void LoadAnimJson(const std::string& registry, const std::string& display_name, AnimRow& row,
            std::optional<std::vector<int>>& orgasm_override, std::vector<char>* speaking_from_file_out)
        {
            auto root = PluginDataDir() / "animations";
            if (!std::filesystem::is_directory(root))
                return;

            auto packs = AnimPackDirs(root);
            // Prefer <registry>.json; then <anim_file>.json (P+ SLSB scene → its SLAL id, the name shipped packs
            // use); else fall back to <display name>.json with warning.
            std::optional<std::filesystem::path> path;
            std::string used_fname;
            if (!registry.empty()) {
                used_fname = registry + ".json";
                path = ResolveAnimFilePath(packs, used_fname, registry);
            }
            if (!path && !row.anim_file.empty() && row.anim_file != registry) {
                used_fname = row.anim_file + ".json";
                path = ResolveAnimFilePath(packs, used_fname, registry);
            }
            if (!path && !display_name.empty()) {
                used_fname = display_name + ".json";
                path = ResolveAnimFilePath(packs, used_fname, registry);
                if (path) {
                    webui_log::warn(
                        "AnimationDB: using display-name anidata '{}' for registry '{}' (prefer registrar filename)",
                        used_fname, registry);
                }
            }
            if (!path)
                return;

            try {
                std::ifstream in(*path);
                nlohmann::json info = nlohmann::json::parse(in);
                if (!info.is_object())
                    return;
                ApplyAnimJsonToRow(info, row, orgasm_override, speaking_from_file_out);
            } catch (const std::exception& e) {
                webui_log::warn("AnimationDB: failed to parse {}: {}", path->string(), e.what());
            } catch (...) {
                webui_log::warn("AnimationDB: failed to parse {}", path->string());
            }
        }

        bool HasTag(const std::unordered_set<std::string>& tags, const char* t)
        {
            return tags.contains(t);
        }

        /// spec.must_tags / suppress_tags, each widened to its synonym cluster. Build once per query.
        struct ExpandedTags
        {
            std::vector<std::vector<std::string>> must;
            std::vector<std::vector<std::string>> suppress;
            std::vector<std::string> any;    // tags_any, all clusters flattened
            std::vector<std::string> prefer; // tags_prefer, all clusters flattened
            std::vector<ExpandedTags> exclude; // one per spec.exclude_filters entry
        };

        std::vector<std::string> ExpandTagLocked(const std::string& raw, SynonymMode mode)
        {
            std::string tag = ToLower(raw);
            if (const auto* map = SynonymMapFor(mode)) {
                if (auto it = map->find(tag); it != map->end())
                    return *it->second;
            }
            return { std::move(tag) };
        }

        ExpandedTags ExpandSpecTagsLocked(const FilterSpec& spec)
        {
            ExpandedTags ex;
            ex.must.reserve(spec.must_tags.size());
            for (const auto& m : spec.must_tags)
                ex.must.push_back(ExpandTagLocked(m, spec.synonyms));
            ex.suppress.reserve(spec.suppress_tags.size());
            for (const auto& s : spec.suppress_tags)
                ex.suppress.push_back(ExpandTagLocked(s, spec.synonyms));
            for (const auto& a : spec.any_tags) {
                for (auto& t : ExpandTagLocked(a, spec.synonyms))
                    ex.any.push_back(std::move(t));
            }
            for (const auto& p : spec.prefer_tags) {
                for (auto& t : ExpandTagLocked(p, spec.synonyms))
                    ex.prefer.push_back(std::move(t));
            }
            ex.exclude.reserve(spec.exclude_filters.size());
            for (const auto& sub : spec.exclude_filters)
                ex.exclude.push_back(ExpandSpecTagsLocked(sub));
            return ex;
        }

        bool HasAnyOf(const std::unordered_set<std::string>& tagset, const std::vector<std::string>& cluster)
        {
            for (const auto& t : cluster) {
                if (tagset.contains(t))
                    return true;
            }
            return false;
        }

        /// Tag part of a filter only (suppress, must AND/OR, any, exclude). Empty filter → true.
        bool TagsMatch(const std::unordered_set<std::string>& tagset, const FilterSpec& spec, const ExpandedTags& ex)
        {
            for (const auto& s : ex.suppress) {
                if (HasAnyOf(tagset, s))
                    return false;
            }
            if (!ex.must.empty()) {
                if (spec.require_all) {
                    for (const auto& m : ex.must) {
                        if (!HasAnyOf(tagset, m))
                            return false;
                    }
                } else {
                    bool any = false;
                    for (const auto& m : ex.must) {
                        if (HasAnyOf(tagset, m)) {
                            any = true;
                            break;
                        }
                    }
                    if (!any)
                        return false;
                }
            }
            if (!ex.any.empty() && !HasAnyOf(tagset, ex.any))
                return false;
            for (size_t i = 0; i < ex.exclude.size() && i < spec.exclude_filters.size(); ++i) {
                const auto& sub = ex.exclude[i];
                // An exclude filter with no positive tags would exclude everything; skip it.
                if (sub.must.empty() && sub.any.empty())
                    continue;
                if (TagsMatch(tagset, spec.exclude_filters[i], sub))
                    return false;
            }
            return true;
        }

        // A position with no orgasm expected (pos_no_orgasm) takes either gender: only human vs creature still counts.
        bool PosNoOrgasm(const AnimRow& row, int i)
        {
            return i >= 0 && i < static_cast<int>(row.pos_no_orgasm.size()) && row.pos_no_orgasm[i] != 0;
        }

        // A position that takes either sex (pos_any_sex, SexLab P+ position masks): only human vs creature counts.
        bool PosAnySex(const AnimRow& row, int i)
        {
            return i >= 0 && i < static_cast<int>(row.pos_any_sex.size()) && row.pos_any_sex[i] != 0;
        }

        // Either gender fits position i: no orgasm expected there, or the position takes either sex.
        bool PosEitherGender(const AnimRow& row, int i)
        {
            return PosNoOrgasm(row, i) || PosAnySex(row, i);
        }

        // FilterSpec::orgasm: which of the row's positions expect an orgasm (pos_no_orgasm; none listed = all do).
        bool OrgasmFits(const AnimRow& row, int mode, const std::vector<CastOrgasm>& cast, bool anySex)
        {
            if (mode <= 0)
                return true;
            if (mode == 5)
                return cast.empty() || !SeatForMatrix(row, cast, anySex).empty();
            int orgasms = 0;
            int other = 0;
            for (int i = 0; i < row.position_count; ++i) {
                if (PosNoOrgasm(row, i))
                    continue;
                ++orgasms;
                const int g = i < static_cast<int>(row.pos_genders.size()) ? row.pos_genders[i] : -1;
                const bool male = g == 0 || g == 2 || PosAnySex(row, i);
                const bool female = g == 1 || g == 3 || PosAnySex(row, i);
                if ((mode == 3 && !male) || (mode == 4 && !female))
                    ++other;
            }
            switch (mode) {
            case 1:
                return orgasms == row.position_count;
            case 2:
                return orgasms == 0;
            case 3:
            case 4:
                return orgasms > 0 && other == 0;
            default:
                return true;
            }
        }

        // SexLab gender g (0 male, 1 female, 2 male creature, 3 female creature) fits row position i.
        bool PosGenderFits(const AnimRow& row, int i, int g)
        {
            if (i < 0 || i >= static_cast<int>(row.pos_genders.size()))
                return false;
            const int have = row.pos_genders[i];
            if (PosEitherGender(row, i))
                return (have >= 2) == (g >= 2);
            return have == g;
        }

        // The row's positions by kind: orgasm-expected male / female / male creature / female creature, and the
        // no-orgasm human / creature positions, which take either gender.
        struct GenderSlots
        {
            int m = 0, f = 0, mc = 0, fc = 0, freeHuman = 0, freeCreature = 0;
        };
        GenderSlots SlotsOf(const AnimRow& row)
        {
            GenderSlots s;
            for (int i = 0; i < static_cast<int>(row.pos_genders.size()); ++i) {
                const int g = row.pos_genders[i];
                if (PosEitherGender(row, i)) {
                    if (g >= 2)
                        ++s.freeCreature;
                    else
                        ++s.freeHuman;
                } else if (g == 0) {
                    ++s.m;
                } else if (g == 1) {
                    ++s.f;
                } else if (g == 2) {
                    ++s.mc;
                } else if (g == 3) {
                    ++s.fc;
                }
            }
            return s;
        }

        // A cast of m / f fixed-sex actors and x intersex ones (either sex) seats in M / F orgasm positions and W
        // free ones (any gender): totals equal, each sex fits its own plus the free positions, and each sex's
        // positions are filled by that sex or intersex. m / f < 0: not asked (the total only when both are given).
        bool CastFits(int m, int f, int x, int M, int F, int W)
        {
            if (m >= 0 && f >= 0 && M + F + W != m + f + x)
                return false;
            if (m >= 0 && (m > M + W || M > m + x))
                return false;
            if (f >= 0 && (f > F + W || F > f + x))
                return false;
            return true;
        }

        // The cast's creatures (FilterSpec::creatures) seat the row's creature positions one-to-one: same count,
        // each position's race key among its creature's keys (either side empty: any species), the creature's
        // pinned position (pos >= 0) honoured, and with checkGender its gender fits (PosGenderFits).
        bool CreaturesFit(const AnimRow& row, const std::vector<CreatureWant>& want, bool checkGender)
        {
            std::vector<int> slots;
            for (int i = 0; i < static_cast<int>(row.pos_genders.size()); ++i) {
                if (row.pos_genders[i] >= 2)
                    slots.push_back(i);
            }
            if (slots.size() != want.size())
                return false;
            const auto fits = [&](const CreatureWant& w, int i) {
                if (w.pos >= 0 && w.pos != i)
                    return false;
                if (checkGender && w.gender >= 2 && !PosGenderFits(row, i, w.gender))
                    return false;
                const std::string have = i < static_cast<int>(row.pos_race_keys.size()) ? row.pos_race_keys[i] : "";
                if (have.empty() || w.race_keys.empty())
                    return true;
                return std::find(w.race_keys.begin(), w.race_keys.end(), ToLower(have)) != w.race_keys.end();
            };
            // At most a handful of creatures: plain backtracking.
            std::vector<bool> used(slots.size(), false);
            const std::function<bool(size_t)> seat = [&](size_t k) {
                if (k == want.size())
                    return true;
                for (size_t s = 0; s < slots.size(); ++s) {
                    if (used[s] || !fits(want[k], slots[s]))
                        continue;
                    used[s] = true;
                    if (seat(k + 1))
                        return true;
                    used[s] = false;
                }
                return false;
            };
            return seat(0);
        }

        // `futa`: at least one actor with penis + pussy. `allfuta` / `futaall`: every human is one (row
        // positions fold futa into male, so the tag is the only marker).
        bool FutaFits(const std::unordered_set<std::string>& tags, int intersex, int humans)
        {
            if (tags.count("allfuta") || tags.count("futaall"))
                return humans > 0 && intersex == humans;
            if (tags.count("futa"))
                return intersex > 0;
            return true;
        }

        // The filter's human cast size and intersex count, when it carries one (matrix, position or gender
        // match, or the rank genders).
        struct FutaCast
        {
            bool known = false;
            int humans = 0;
            int intersex = 0;
        };
        FutaCast FutaCastOf(const FilterSpec& spec)
        {
            FutaCast c;
            if (spec.orgasm == 5 && !spec.cast_orgasm.empty()) {
                c.known = true;
                c.humans = static_cast<int>(spec.cast_orgasm.size());
                for (const auto& a : spec.cast_orgasm)
                    c.intersex += a.sex == 2 ? 1 : 0;
            } else if (spec.position_match && !spec.pos_genders.empty()) {
                c.known = true;
                for (size_t i = 0; i < spec.pos_genders.size(); ++i) {
                    if (spec.pos_genders[i] < 2)
                        ++c.humans;
                    if (i < spec.pos_intersex.size() && spec.pos_intersex[i])
                        ++c.intersex;
                }
            } else if (spec.gender_match && (spec.males >= 0 || spec.females >= 0 || spec.intersex > 0)) {
                c.known = true;
                c.intersex = spec.intersex;
                c.humans = std::max(spec.males, 0) + std::max(spec.females, 0) + spec.intersex;
            }
            return c;
        }

        bool MatchesFilter(const AnimRow& row, const FilterSpec& spec, const ExpandedTags& ex)
        {
            if (spec.enabled_only && !row.enabled)
                return false;
            if (spec.actor_count && *spec.actor_count > 0 && row.position_count != *spec.actor_count)
                return false;
            if (spec.creature == 1 && !row.has_creature)
                return false;
            if (spec.creature == 2 && row.has_creature)
                return false;
            // Creature casts: the row's creature positions must take these species (any filter mode); genders
            // too under gender / position match.
            if (!spec.creatures.empty() &&
                (!row.has_creature || !CreaturesFit(row, spec.creatures, spec.gender_match || spec.position_match)))
                return false;

            // Within a cluster any member matches; require_all is AND/OR across requested tags.
            std::unordered_set<std::string> tagset(row.tags.begin(), row.tags.end());
            if (!TagsMatch(tagset, spec, ex))
                return false;

            if (spec.position_match) {
                if (static_cast<int>(spec.pos_genders.size()) != row.position_count)
                    return false;
                for (int i = 0; i < row.position_count; ++i) {
                    if (i >= static_cast<int>(row.pos_genders.size()))
                        return false;
                    // Intersex (penis + pussy) fills any male or female position. No orgasm expected: either gender.
                    const bool intersex = i < static_cast<int>(spec.pos_intersex.size()) && spec.pos_intersex[i];
                    if (intersex ? (row.pos_genders[i] != 0 && row.pos_genders[i] != 1)
                                 : !PosGenderFits(row, i, spec.pos_genders[i]))
                        return false;
                    // spec.creatures (race-key sets, CreaturesFit above) supersedes the single-key compare.
                    if (spec.creatures.empty() && i < static_cast<int>(spec.pos_race_keys.size()) &&
                        !spec.pos_race_keys[i].empty()) {
                        std::string want = ToLower(spec.pos_race_keys[i]);
                        std::string have =
                            i < static_cast<int>(row.pos_race_keys.size()) ? row.pos_race_keys[i] : "";
                        if (have != want)
                            return false;
                    }
                }
            }

            if (spec.gender_match) {
                // No-orgasm positions take either gender (GenderSlots' free ones).
                const GenderSlots slots = SlotsOf(row);
                if (spec.intersex > 0) {
                    // Each intersex actor takes a male or a female slot: the human slots add up to the human cast.
                    if (!CastFits(std::max(spec.males, 0), std::max(spec.females, 0), spec.intersex, slots.m, slots.f,
                            slots.freeHuman))
                        return false;
                } else if (!CastFits(spec.males, spec.females, 0, slots.m, slots.f, slots.freeHuman)) {
                    return false;
                }
                // spec.creatures already seated the creatures with their genders (CreaturesFit).
                if (spec.creatures.empty() &&
                    !CastFits(spec.male_creatures, spec.female_creatures, 0, slots.mc, slots.fc, slots.freeCreature))
                    return false;
            }

            if (!OrgasmFits(row, spec.orgasm, spec.cast_orgasm, spec.cast_any_sex))
                return false;

            // Futa rows need futa in the cast, as SexLab 1.66 filters them (sslThreadModel RestrictGenderTag).
            if (const auto cast = FutaCastOf(spec); cast.known && !FutaFits(tagset, cast.intersex, cast.humans))
                return false;

            if (spec.has_description != 0) {
                const bool any = AnimationDB::RowHasAnyDescription(row);
                if (spec.has_description == 1 && !any)
                    return false;
                if (spec.has_description == 2 && any)
                    return false;
            }
            if (!spec.name_contains.empty() && ToLower(row.name).find(spec.name_contains) == std::string::npos)
                return false;
            if (spec.favorites_only && !g_favorites.count(ToLower(row.registry)))
                return false;
            return true;
        }

        // FilterSpec::rank gender tier: 0 = row positions match the cast in cast order or in SexLab's
        // females-first seating, 1 = same gender counts in any position, 2 = anything else.
        int RankGenderTier(const AnimRow& row, const std::vector<int>& cast, int intersex)
        {
            if (cast.empty())
                return 0;
            {
                const int humans = static_cast<int>(std::count_if(cast.begin(), cast.end(), [](int g) { return g < 2; }));
                const std::unordered_set<std::string> tagset(row.tags.begin(), row.tags.end());
                if (!FutaFits(tagset, intersex, humans))
                    return 2;
            }
            // No-orgasm positions take either gender (PosGenderFits / CastFits).
            const auto inOrder = [&](const std::vector<int>& order) {
                if (order.size() != row.pos_genders.size())
                    return false;
                for (int i = 0; i < static_cast<int>(order.size()); ++i) {
                    if (!PosGenderFits(row, i, order[i]))
                        return false;
                }
                return true;
            };
            if (inOrder(cast))
                return 0;
            std::vector<int> femalesFirst = cast;
            std::stable_partition(femalesFirst.begin(), femalesFirst.end(), [](int g) { return g == 1; });
            if (inOrder(femalesFirst))
                return 0;
            int counts[4] = { 0, 0, 0, 0 };
            for (int g : cast) {
                if (g >= 0 && g < 4)
                    ++counts[g];
            }
            const GenderSlots slots = SlotsOf(row);
            if (CastFits(counts[0], counts[1], 0, slots.m, slots.f, slots.freeHuman) &&
                CastFits(counts[2], counts[3], 0, slots.mc, slots.fc, slots.freeCreature))
                return 1;
            return 2;
        }

        nlohmann::json GetJsonField(const nlohmann::json& j, const char* key)
        {
            if (j.contains(key))
                return j[key];
            std::string alt = key;
            if (!alt.empty() && alt[0] == '_') {
                // also try without underscore
            }
            return nlohmann::json();
        }
    }

    bool RowHasAnyDescription(const AnimRow& row)
    {
        for (int v : row.stage_has_description) {
            if (v != 0)
                return true;
        }
        for (const auto& [_, desc] : row.stage_descriptions) {
            if (!desc.empty())
                return true;
        }
        return false;
    }

    int ParseHasDescriptionMode(const nlohmann::json& j)
    {
        if (j.contains("_has_description")) {
            const auto& v = j["_has_description"];
            if (v.is_boolean())
                return v.get<bool>() ? 1 : 0;
            if (v.is_string()) {
                const auto s = ToLower(v.get<std::string>());
                if (s == "described" || s == "has")
                    return 1;
                if (s == "undescribed" || s == "none")
                    return 2;
            }
        }
        if (j.contains("has_description") && j["has_description"].is_boolean())
            return j["has_description"].get<bool>() ? 1 : 0;
        return 0;
    }

    int ParseOrgasmMode(const std::string& s)
    {
        const auto v = ToLower(s);
        if (v == "all")
            return 1;
        if (v == "none")
            return 2;
        if (v == "male")
            return 3;
        if (v == "female")
            return 4;
        if (v == "cast")
            return 5;
        return 0;
    }

    void ParseCastOrgasm(const nlohmann::json& j, FilterSpec& spec)
    {
        if (!j.contains("_cast_orgasm") || !j["_cast_orgasm"].is_array())
            return;
        spec.cast_orgasm.clear();
        for (const auto& el : j["_cast_orgasm"]) {
            if (!el.is_object())
                continue;
            CastOrgasm a;
            if (el.contains("_sex")) {
                const auto& v = el["_sex"];
                if (v.is_number())
                    a.sex = std::clamp(v.get<int>(), 0, 2);
                else if (v.is_string()) {
                    const auto t = ToLower(v.get<std::string>());
                    a.sex = t == "female" || t == "f" ? 1 : (t == "intersex" || t == "futa" || t == "x") ? 2 : 0;
                }
            }
            if (el.contains("_orgasm")) {
                const auto& v = el["_orgasm"];
                // true / non-zero positive = must, false / 0 = must not, negative = either (-1).
                if (v.is_boolean())
                    a.orgasm = v.get<bool>() ? 1 : 0;
                else if (v.is_number()) {
                    const double d = v.get<double>();
                    a.orgasm = d < 0 ? -1 : (d != 0 ? 1 : 0);
                }
            }
            if (el.contains("_first")) {
                const auto& v = el["_first"];
                a.first = v.is_boolean() ? v.get<bool>() : (v.is_number() && v.get<double>() != 0);
            }
            spec.cast_orgasm.push_back(a);
        }
        if (j.contains("_cast_any_sex")) {
            const auto& v = j["_cast_any_sex"];
            spec.cast_any_sex = v.is_boolean() ? v.get<bool>() : (v.is_number() && v.get<double>() != 0);
        }
    }

    std::vector<int> SeatForMatrix(const AnimRow& row, const std::vector<CastOrgasm>& cast, bool anySex)
    {
        std::vector<int> human;
        for (int i = 0; i < static_cast<int>(row.pos_genders.size()); ++i) {
            if (row.pos_genders[i] < 2)
                human.push_back(i);
        }
        if (cast.empty() || human.size() != cast.size())
            return {};
        std::vector<int> seat(cast.size(), -1);
        std::vector<bool> used(human.size(), false);
        const auto fits = [&](const CastOrgasm& a, int pos) {
            // A pinned actor sits in position 0 only (the backtracking keeps position 0 free for it).
            if (a.first && pos != 0)
                return false;
            const bool posOrgasm = !PosNoOrgasm(row, pos);
            if (a.orgasm >= 0 && posOrgasm != (a.orgasm != 0))
                return false;
            if (!posOrgasm || anySex || PosAnySex(row, pos))
                return true;  // no-orgasm and any-sex positions take either human sex
            const int g = row.pos_genders[pos];
            return a.sex == 2 ? (g == 0 || g == 1) : g == a.sex;
        };
        std::function<bool(size_t)> place = [&](size_t k) {
            if (k == cast.size())
                return true;
            for (size_t h = 0; h < human.size(); ++h) {
                if (used[h] || !fits(cast[k], human[h]))
                    continue;
                used[h] = true;
                seat[k] = human[h];
                if (place(k + 1))
                    return true;
                used[h] = false;
            }
            return false;
        };
        return place(0) ? seat : std::vector<int>{};
    }

    std::string ToLower(std::string s)
    {
        std::transform(s.begin(), s.end(), s.begin(),
            [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
        return s;
    }

    int ParseGenderToken(const nlohmann::json& v)
    {
        if (v.is_number_integer()) {
            const int g = v.get<int>();
            return g >= 0 && g <= 3 ? g : -1;
        }
        if (v.is_string()) {
            const std::string t = ToLower(v.get<std::string>());
            if (t == "m" || t == "male")
                return 0;
            if (t == "f" || t == "female")
                return 1;
            if (t == "mc")
                return 2;
            if (t == "fc")
                return 3;
        }
        return -1;
    }

    std::string CreaturesLogText(const FilterSpec& spec)
    {
        if (spec.creatures.empty())
            return "-";
        std::string out;
        for (const auto& w : spec.creatures) {
            if (!out.empty())
                out += ',';
            out += w.gender == 3 ? "fc" : w.gender == 2 ? "mc" : "c";
            out += ':';
            if (w.race_keys.empty())
                out += '*';
            for (size_t i = 0; i < w.race_keys.size(); ++i)
                out += (i ? "|" : "") + w.race_keys[i];
            if (w.pos >= 0)
                out += "@" + std::to_string(w.pos);
        }
        return out;
    }

    void ParseCreatureKeys(const nlohmann::json& j, FilterSpec& spec)
    {
        if (!j.contains("_creatures") || !j["_creatures"].is_array())
            return;
        for (const auto& el : j["_creatures"]) {
            if (!el.is_object())
                continue;
            CreatureWant w;
            if (el.contains("_gender"))
                w.gender = ParseGenderToken(el["_gender"]);
            if (el.contains("_pos") && el["_pos"].is_number_integer())
                w.pos = el["_pos"].get<int>();
            const auto add = [&](std::string k) {
                k = ToLower(k);
                k.erase(0, k.find_first_not_of(" \t"));
                k.erase(k.find_last_not_of(" \t") + 1);
                if (!k.empty() && std::find(w.race_keys.begin(), w.race_keys.end(), k) == w.race_keys.end())
                    w.race_keys.push_back(k);
            };
            if (el.contains("_race_keys")) {
                const auto& rk = el["_race_keys"];
                if (rk.is_array()) {
                    for (const auto& k : rk) {
                        if (k.is_string())
                            add(k.get<std::string>());
                    }
                } else if (rk.is_string()) {
                    std::string csv = rk.get<std::string>();
                    size_t start = 0;
                    while (start <= csv.size()) {
                        const size_t comma = csv.find(',', start);
                        add(csv.substr(start, comma == std::string::npos ? std::string::npos : comma - start));
                        if (comma == std::string::npos)
                            break;
                        start = comma + 1;
                    }
                }
            }
            spec.creatures.push_back(std::move(w));
        }
    }

    std::string SanitizeTag(std::string tag)
    {
        tag = ToLower(std::move(tag));
        // trim
        size_t b = 0;
        while (b < tag.size() && (tag[b] == ' ' || tag[b] == '\t'))
            ++b;
        size_t e = tag.size();
        while (e > b && (tag[e - 1] == ' ' || tag[e - 1] == '\t'))
            --e;
        if (e <= b)
            return {};
        tag = tag.substr(b, e - b);
        if (tag == "pussy")
            return "vaginal";
        if (tag == "mouth" || tag == "tongue")
            return "oral";
        if (tag == "ass")
            return "anal";
        if (tag == "whipping")
            return "whip";
        if (tag == "hugging")
            return "hug";
        if (tag == "cuddle")
            return "cuddling";
        if (tag == "single hug")
            return "hug";
        return tag;
    }

    std::vector<std::string> ParseSanitizeTagsCsv(const std::string& csv)
    {
        std::vector<std::string> out;
        std::unordered_set<std::string> seen;
        for (const auto& raw : SplitCsv(csv)) {
            std::string t = SanitizeTag(raw);
            if (t.empty() || seen.contains(t))
                continue;
            seen.insert(t);
            out.push_back(std::move(t));
        }
        return out;
    }

    namespace
    {
        bool AnyAnimHasAllTagsLocked(const std::vector<std::string>& must, int actor_count, SynonymMode mode,
            const FilterSpec* base)
        {
            FilterSpec spec = base ? *base : FilterSpec{};
            spec.must_tags.insert(spec.must_tags.end(), must.begin(), must.end());
            spec.require_all = true;
            spec.enabled_only = true;
            spec.synonyms = mode;
            if (actor_count > 0)
                spec.actor_count = actor_count;
            const auto ex = ExpandSpecTagsLocked(spec);
            for (const auto& [_, row] : g_rows) {
                if (MatchesFilter(row, spec, ex))
                    return true;
            }
            return false;
        }

        std::string TrimLower(std::string s)
        {
            s = ToLower(std::move(s));
            const auto b = s.find_first_not_of(" \t");
            if (b == std::string::npos)
                return {};
            const auto e = s.find_last_not_of(" \t");
            return s.substr(b, e - b + 1);
        }

        /// Parses {"clusters": [[...], ...]}. Members are lowercased + trimmed only (row tags are not
        /// SanitizeTag'd, so "pussy" must stay "pussy"). A member already in another cluster merges the two.
        SynonymMap LoadSynonymsFile(const std::filesystem::path& path)
        {
            SynonymMap out;
            std::error_code ec;
            if (!std::filesystem::exists(path, ec)) {
                webui_log::warn("AnimationDB: synonyms file missing {} (literal tags only)", path.string());
                return out;
            }
            nlohmann::json j;
            try {
                std::ifstream f(path);
                j = nlohmann::json::parse(f);
            } catch (const std::exception& e) {
                webui_log::warn("AnimationDB: failed to parse {}: {}", path.string(), e.what());
                return out;
            }
            if (!j.contains("clusters") || !j["clusters"].is_array()) {
                webui_log::warn("AnimationDB: {} has no \"clusters\" array", path.string());
                return out;
            }

            std::vector<std::vector<std::string>> clusters;
            std::unordered_map<std::string, size_t> owner;
            for (const auto& arr : j["clusters"]) {
                if (!arr.is_array())
                    continue;
                const size_t idx = clusters.size();
                clusters.emplace_back();
                for (const auto& el : arr) {
                    if (!el.is_string())
                        continue;
                    std::string tag = TrimLower(el.get<std::string>());
                    if (tag.empty())
                        continue;
                    auto it = owner.find(tag);
                    if (it == owner.end()) {
                        owner[tag] = idx;
                        clusters[idx].push_back(std::move(tag));
                    } else if (it->second != idx) {
                        const size_t other = it->second;
                        webui_log::warn("AnimationDB: {} tag '{}' in two clusters; merging", path.filename().string(), tag);
                        for (auto& m : clusters[other]) {
                            owner[m] = idx;
                            clusters[idx].push_back(std::move(m));
                        }
                        clusters[other].clear();
                    }
                }
            }

            size_t live = 0;
            for (auto& c : clusters) {
                if (c.size() < 2)
                    continue;
                ++live;
                auto shared = std::make_shared<const std::vector<std::string>>(std::move(c));
                for (const auto& m : *shared)
                    out[m] = shared;
            }
            webui_log::info("AnimationDB: synonyms {} clusters={} tags={}", path.filename().string(), live, out.size());
            return out;
        }

        /// Parses a flat ["tag", ...] array (lowercased + trimmed). Missing file → empty (no derived tag).
        std::unordered_set<std::string> LoadDerivedTagsFile(const std::filesystem::path& path)
        {
            std::unordered_set<std::string> out;
            std::error_code ec;
            if (!std::filesystem::exists(path, ec)) {
                webui_log::warn("AnimationDB: derived tags file missing {}", path.string());
                return out;
            }
            try {
                std::ifstream f(path);
                const auto j = nlohmann::json::parse(f);
                if (j.is_array()) {
                    for (const auto& el : j) {
                        if (!el.is_string())
                            continue;
                        std::string tag = TrimLower(el.get<std::string>());
                        if (!tag.empty())
                            out.insert(std::move(tag));
                    }
                }
            } catch (const std::exception& e) {
                webui_log::warn("AnimationDB: failed to parse {}: {}", path.string(), e.what());
            }
            webui_log::info("AnimationDB: {} n={}", path.filename().string(), out.size());
            return out;
        }
    }

    SynonymMode ParseSynonymMode(const std::string& s)
    {
        const std::string m = TrimLower(s);
        if (m == "strict")
            return SynonymMode::Strict;
        if (m == "none")
            return SynonymMode::None;
        return SynonymMode::Broad;
    }

    void LoadSynonyms()
    {
        const auto dir = PluginDataDir();
        auto strict = LoadSynonymsFile(dir / "synonyms-strict.json");
        auto broad = LoadSynonymsFile(dir / "synonyms-broad.json");
        auto sex_tags = LoadDerivedTagsFile(dir / "sex_tags.json");
        auto restraint_tags = LoadDerivedTagsFile(dir / "restraint_tags.json");
        auto rape_tags = LoadDerivedTagsFile(dir / "rape_tags.json");
        auto necro_tags = LoadDerivedTagsFile(dir / "necro_tags.json");
        auto cuddle_tags = LoadDerivedTagsFile(dir / "cuddle_tags.json");
        auto loving_tags = LoadDerivedTagsFile(dir / "loving_tags.json");
        std::lock_guard lock(g_mutex);
        g_syn[0] = std::move(strict);
        g_syn[1] = std::move(broad);
        g_scene_filters.clear(); // scene settings reload at the same points as the synonym files
        g_sex_tags = std::move(sex_tags);
        g_restraint_tags = std::move(restraint_tags);
        g_rape_tags = std::move(rape_tags);
        g_necro_tags = std::move(necro_tags);
        g_cuddle_tags = std::move(cuddle_tags);
        g_loving_tags = std::move(loving_tags);
        int added = 0;
        for (auto& [reg, row] : g_rows) {
            if (ApplyDerivedTagsLocked(row)) {
                UpsertRowLocked(row);
                ++added;
            }
        }
        if (added)
            RebuildTagIndexLocked();
        webui_log::info("AnimationDB: derived tags added to {} rows", added);
    }

    std::vector<std::string> SynonymsOf(const std::string& tag, SynonymMode mode)
    {
        std::lock_guard lock(g_mutex);
        return ExpandTagLocked(tag, mode);
    }

    std::string ResolveTags(const std::string& tags_csv, int actor_count, SynonymMode mode, const FilterSpec* base)
    {
        SNSL_PROF("animdb.resolve_tags");
        auto tags = ParseSanitizeTagsCsv(tags_csv);
        if (tags.empty())
            return {};

        std::lock_guard lock(g_mutex);
        const int n = static_cast<int>(tags.size());
        // Largest subset first; within size, lex combinations prefer earlier indices.
        for (int k = n; k >= 1; --k) {
            std::vector<int> idx(static_cast<size_t>(k));
            for (int i = 0; i < k; ++i)
                idx[static_cast<size_t>(i)] = i;
            while (true) {
                std::vector<std::string> subset;
                subset.reserve(static_cast<size_t>(k));
                for (int i : idx)
                    subset.push_back(tags[static_cast<size_t>(i)]);
                if (AnyAnimHasAllTagsLocked(subset, actor_count, mode, base))
                    return TagsCsv(subset);

                // next combination in lex order
                int t = k - 1;
                while (t >= 0 && idx[static_cast<size_t>(t)] == n - k + t)
                    --t;
                if (t < 0)
                    break;
                ++idx[static_cast<size_t>(t)];
                for (int j = t + 1; j < k; ++j)
                    idx[static_cast<size_t>(j)] = idx[static_cast<size_t>(j - 1)] + 1;
            }
        }
        return {};
    }

    std::string AppendMatchingTags(const std::string& resolved_csv, const std::vector<std::string>& extra,
        int actor_count, SynonymMode mode, const FilterSpec* base)
    {
        auto tags = ParseSanitizeTagsCsv(resolved_csv);
        if (tags.empty() || extra.empty())
            return resolved_csv;

        std::lock_guard lock(g_mutex);
        bool added = false;
        for (const auto& raw : extra) {
            const std::string tag = SanitizeTag(raw);
            if (tag.empty() || std::find(tags.begin(), tags.end(), tag) != tags.end())
                continue;
            tags.push_back(tag);
            if (AnyAnimHasAllTagsLocked(tags, actor_count, mode, base))
                added = true;
            else
                tags.pop_back();
        }
        return added ? TagsCsv(tags) : resolved_csv;
    }

    bool CsvHasTag(const std::string& tags_csv, const std::string& tag)
    {
        const std::string needle = SanitizeTag(tag);
        if (needle.empty())
            return false;
        // Strict clusters only (true equivalents: kiss = kissing); hug stays apart from cuddling.
        std::vector<std::string> cluster;
        {
            std::lock_guard lock(g_mutex);
            cluster = ExpandTagLocked(needle, SynonymMode::Strict);
        }
        for (const auto& t : ParseSanitizeTagsCsv(tags_csv)) {
            if (std::find(cluster.begin(), cluster.end(), t) != cluster.end())
                return true;
        }
        return false;
    }

    namespace
    {

        std::vector<std::string> SceneCsvOrArray(const nlohmann::json& v)
        {
            std::vector<std::string> out;
            auto add = [&](const std::string& raw) {
                std::string t = TrimLower(raw);
                if (!t.empty() && std::find(out.begin(), out.end(), t) == out.end())
                    out.push_back(std::move(t));
            };
            if (v.is_string()) {
                for (const auto& p : SplitCsv(v.get<std::string>()))
                    add(p);
            } else if (v.is_array()) {
                for (const auto& el : v) {
                    if (el.is_string())
                        add(el.get<std::string>());
                }
            }
            return out;
        }

        /// One scenes/<name>.json as written (no default merge). Missing/bad file → found=false.
        SceneSettingFilter ReadSceneSettingFileLocked(const std::string& name)
        {
            const std::string key = TrimLower(name);
            if (auto it = g_scene_filters.find(key); it != g_scene_filters.end())
                return it->second;
            SceneSettingFilter f;
            const auto path = PluginDataDir() / "scenes" / (key + ".json");
            std::error_code ec;
            if (!key.empty() && std::filesystem::exists(path, ec)) {
                try {
                    std::ifstream in(path);
                    const auto j = nlohmann::json::parse(in);
                    f.found = true;
                    if (j.contains("synonyms") && j["synonyms"].is_string())
                        f.synonyms = ParseSynonymMode(j["synonyms"].get<std::string>());
                    if (j.contains("tags"))
                        f.tags = SceneCsvOrArray(j["tags"]);
                    if (j.contains("tags_suppress"))
                        f.tags_suppress = SceneCsvOrArray(j["tags_suppress"]);
                    if (j.contains("tags_any"))
                        f.tags_any = SceneCsvOrArray(j["tags_any"]);
                    if (j.contains("tags_prefer"))
                        f.tags_prefer = SceneCsvOrArray(j["tags_prefer"]);
                    if (j.contains("tags_suppress_unless_bound"))
                        f.tags_suppress_unless_bound = SceneCsvOrArray(j["tags_suppress_unless_bound"]);
                    if (j.contains("assume_bound"))
                        f.assume_bound = j["assume_bound"].is_boolean() ? j["assume_bound"].get<bool>()
                                         : j["assume_bound"].is_number() && j["assume_bound"].get<double>() != 0;
                    if (j.contains("exclude_settings"))
                        f.exclude_settings = SceneCsvOrArray(j["exclude_settings"]);
                } catch (const std::exception& e) {
                    webui_log::warn("AnimationDB: scene setting {} parse failed: {}", path.string(), e.what());
                    f = SceneSettingFilter{};
                }
            }
            g_scene_filters[key] = f;
            return f;
        }

        /// Tag filter an `exclude_settings` entry stands for: its own tags / tags_any / tags_suppress.
        std::optional<FilterSpec> ExcludeFilterForLocked(const std::string& name)
        {
            const auto f = ReadSceneSettingFileLocked(name);
            if (!f.found || (f.tags.empty() && f.tags_any.empty())) {
                webui_log::warn("AnimationDB: exclude_settings '{}' has no tags/tags_any (ignored)", name);
                return std::nullopt;
            }
            FilterSpec sub;
            sub.must_tags = f.tags;
            sub.require_all = true;
            sub.any_tags = f.tags_any;
            sub.suppress_tags = f.tags_suppress;
            sub.synonyms = f.synonyms.value_or(SynonymMode::Broad);
            return sub;
        }
    }

    SceneSettingFilter LoadSceneSettingFilter(const std::string& name)
    {
        std::lock_guard lock(g_mutex);
        SceneSettingFilter out = ReadSceneSettingFileLocked("default");
        const std::string key = TrimLower(name);
        if (key.empty() || key == "default")
            return out;
        const auto named = ReadSceneSettingFileLocked(key);
        if (!named.found)
            return out;
        // Named file wins per key it sets (same layering as Papyrus LoadSetting default → setting).
        out.found = true;
        if (named.synonyms)
            out.synonyms = named.synonyms;
        if (!named.tags.empty())
            out.tags = named.tags;
        if (!named.tags_suppress.empty())
            out.tags_suppress = named.tags_suppress;
        if (!named.tags_any.empty())
            out.tags_any = named.tags_any;
        if (!named.tags_prefer.empty())
            out.tags_prefer = named.tags_prefer;
        if (!named.tags_suppress_unless_bound.empty())
            out.tags_suppress_unless_bound = named.tags_suppress_unless_bound;
        out.assume_bound = named.assume_bound;
        if (!named.exclude_settings.empty())
            out.exclude_settings = named.exclude_settings;
        return out;
    }

    namespace
    {
        void AppendUnique(std::vector<std::string>& dst, const std::vector<std::string>& src)
        {
            for (const auto& t : src) {
                if (std::find(dst.begin(), dst.end(), t) == dst.end())
                    dst.push_back(t);
            }
        }
    }

    bool AsksBound(const FilterSpec& spec)
    {
        // The restraint tags (restraint_tags.json, which derive restrained) and the worn-device tags.
        static const char* kBoundTags[] = { "restrained", "bound", "bondage", "armbinder", "yoke", "cuffs", "cuffed",
            "rope", "chains", "hogtied", "deviousdevice" };
        const auto asks = [](const std::vector<std::string>& tags) {
            for (const auto& tag : tags) {
                const auto lower = ToLower(tag);
                for (const char* b : kBoundTags) {
                    if (lower == b)
                        return true;
                }
            }
            return false;
        };
        return asks(spec.must_tags) || asks(spec.any_tags);
    }

    bool AsksBoundCsv(const std::string& csv)
    {
        FilterSpec probe;
        std::string cur;
        for (const char c : csv + ",") {
            if (c != ',') {
                cur += c;
                continue;
            }
            const auto b = cur.find_first_not_of(" \t");
            const auto e = cur.find_last_not_of(" \t");
            if (b != std::string::npos)
                probe.must_tags.push_back(cur.substr(b, e - b + 1));
            cur.clear();
        }
        return AsksBound(probe);
    }

    void SuppressUnlessBound(FilterSpec& spec, bool bound)
    {
        if (!bound && !AsksBound(spec))
            AppendUnique(spec.suppress_tags, { "restrained" });
    }

    bool AsksNecro(const FilterSpec& spec)
    {
        const auto asks = [](const std::vector<std::string>& tags) {
            for (const auto& tag : tags) {
                if (ToLower(tag) == kNecroTag)
                    return true;
            }
            return false;
        };
        return asks(spec.must_tags) || asks(spec.any_tags);
    }

    bool SuppressUnlessDead(FilterSpec& spec, bool anyDead)
    {
        if (anyDead || AsksNecro(spec))
            return false;
        if (std::find(spec.suppress_tags.begin(), spec.suppress_tags.end(), kNecroTag) != spec.suppress_tags.end())
            return false;
        spec.suppress_tags.emplace_back(kNecroTag);
        return true;
    }

    bool ApplySceneSetting(FilterSpec& spec, const std::string& name, bool bound)
    {
        const auto f = LoadSceneSettingFilter(name);
        AppendUnique(spec.any_tags, f.tags_any);
        AppendUnique(spec.prefer_tags, f.tags_prefer);
        // Bound only when the cast wears heavy bondage (WearsHeavyBondage, whatever the DD tag setting) or asked
        // for it; most actors are not bound.
        if (f.assume_bound)
            bound = true;
        if (!bound)
            AppendUnique(spec.suppress_tags, f.tags_suppress_unless_bound);
        std::lock_guard lock(g_mutex);
        for (const auto& ex : f.exclude_settings) {
            if (auto sub = ExcludeFilterForLocked(ex))
                spec.exclude_filters.push_back(std::move(*sub));
        }
        return bound;
    }

    FilterSpec SceneSettingResolveBase(const std::string& name, bool bound)
    {
        FilterSpec base;
        const auto f = LoadSceneSettingFilter(name);
        base.must_tags = f.tags;
        base.suppress_tags = f.tags_suppress;
        base.synonyms = f.synonyms.value_or(SynonymMode::Broad);
        SuppressUnlessBound(base, ApplySceneSetting(base, name, bound));
        // ResolveTags only asks "does any animation exist"; preference never empties a probe.
        base.prefer_tags.clear();
        return base;
    }

    void ParseSceneFilterKeys(const nlohmann::json& j, FilterSpec& spec, std::optional<bool> bound_override)
    {
        if (j.contains("_any_tags"))
            for (auto& t : SceneCsvOrArray(j["_any_tags"]))
                spec.any_tags.push_back(std::move(t));
        if (j.contains("_prefer_tags"))
            for (auto& t : SceneCsvOrArray(j["_prefer_tags"]))
                spec.prefer_tags.push_back(std::move(t));
        if (j.contains("_exclude_settings")) {
            std::lock_guard lock(g_mutex);
            for (const auto& name : SceneCsvOrArray(j["_exclude_settings"])) {
                if (auto sub = ExcludeFilterForLocked(name))
                    spec.exclude_filters.push_back(std::move(*sub));
            }
        }
        // Bound animations are left out unless the cast wears heavy bondage (bound_override: the caller scanned
        // _form_ids), the query says _bound, its setting assumes it, or it asks for bound tags. Only for a query that
        // knows its cast or setting; a plain browse (no _form_ids, _bound or _setting) is unchanged.
        const bool hasSetting = j.contains("_setting") && j["_setting"].is_string();
        const bool hasBound = j.contains("_bound");
        if (!hasSetting && !hasBound && !bound_override)
            return;
        bool bound = false;
        if (bound_override)
            bound = *bound_override;
        else if (hasBound)
            bound = j["_bound"].is_boolean() ? j["_bound"].get<bool>()
                    : j["_bound"].is_number() && j["_bound"].get<double>() != 0;
        if (hasSetting)
            bound = ApplySceneSetting(spec, j["_setting"].get<std::string>(), bound);
        SuppressUnlessBound(spec, bound);
    }

    std::filesystem::path PluginDataDir()
    {
        HMODULE hm = nullptr;
        if (GetModuleHandleExW(
                GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                reinterpret_cast<LPCWSTR>(&PluginDataDir), &hm)) {
            wchar_t buf[MAX_PATH]{};
            if (GetModuleFileNameW(hm, buf, MAX_PATH)) {
                // Next to the DLL even before the folder exists (MO2 overwrite / first run); unchanged behavior.
                return std::filesystem::path(buf).parent_path() / "SkyrimNet_SexLab";
            }
        }
        return std::filesystem::current_path() / "Data" / "SKSE" / "Plugins" / "SkyrimNet_SexLab";
    }

    // Tags where both partners are stimulated, so a female at position 1 expects an orgasm too.
    bool HasMutualFemaleTag(const std::unordered_set<std::string>& tags)
    {
        return HasTag(tags, "doubledildo") || HasTag(tags, "tribbing") || HasTag(tags, "scissoring");
    }

    std::vector<int> InferOrgasmExpected(int position_count, const std::vector<int>& pos_genders,
        const std::unordered_set<std::string>& tags,
        const std::optional<std::vector<int>>& file_override)
    {
        if (file_override && static_cast<int>(file_override->size()) == position_count)
            return *file_override;

        std::vector<int> out(std::max(0, position_count), 1);
        if (position_count > 2)
            return out;

        for (int i = 0; i < position_count; ++i) {
            int gender = i < static_cast<int>(pos_genders.size()) ? pos_genders[i] : 0;
            bool has_pussy = gender == 1 || gender == 3;
            bool has_penis = gender == 0 || gender == 2;

            if (HasTag(tags, "estrus")) {
                out[i] = 1;
            } else if (HasTag(tags, "69") || HasTag(tags, "masturbation")) {
                out[i] = 1;
            } else if (has_pussy && HasMutualFemaleTag(tags)) {
                out[i] = 1;
            } else if (i == 0) {
                if (has_pussy && (HasTag(tags, "vaginal") || HasTag(tags, "cunnilingus") ||
                                     HasTag(tags, "lesbian") || HasTag(tags, "fingering") ||
                                     HasTag(tags, "dildo")))
                    out[i] = 1;
                else if (has_penis && (HasTag(tags, "blowjob") || HasTag(tags, "oral")))
                    out[i] = 1;
                else if (HasTag(tags, "anal") || HasTag(tags, "fisting"))
                    out[i] = 1;
                else
                    out[i] = 0;
            } else {
                if (has_penis && (HasTag(tags, "vaginal") || HasTag(tags, "boobjob") ||
                                     HasTag(tags, "blowjob") || HasTag(tags, "handjob") ||
                                     HasTag(tags, "footjob") || HasTag(tags, "thighjob") ||
                                     HasTag(tags, "oral") || HasTag(tags, "anal")))
                    out[i] = 1;
                else
                    out[i] = 0;
            }
        }
        return out;
    }

    bool HasSexualActTag(const std::unordered_set<std::string>& tags)
    {
        static const char* kActTags[] = { "vaginal", "cunnilingus", "lesbian", "fingering", "dildo",
            "blowjob", "oral", "anal", "fisting", "boobjob", "handjob", "footjob", "thighjob", "69",
            "masturbation", "estrus" };
        for (const char* t : kActTags) {
            if (HasTag(tags, t))
                return true;
        }
        return false;
    }

    void InferSpeakingModifiers(const std::vector<int>& pos_no_orgasm,
        const std::unordered_set<std::string>& tags, std::vector<std::string>& out_csv_per_pos)
    {
        // Tag-derived: gentle / nonsexual activity → empty list for all actors.
        // Only when no real sexual-act tag is also present (e.g. "69 holding" must
        // still get pleasure speaking; "holding" alone should not).
        if (!HasSexualActTag(tags) &&
            (HasTag(tags, "cuddling") || HasTag(tags, "kissing") || HasTag(tags, "hug") ||
                HasTag(tags, "holding") || HasTag(tags, "lovingkiss"))) {
            out_csv_per_pos.assign(pos_no_orgasm.size(), "");
            return;
        }
        // orgasm_expected 1 (pos_no_orgasm 0) → _pleasure_; not expected → empty.
        // Pain tags may append _pain_ for position 0 when expected.
        out_csv_per_pos.assign(pos_no_orgasm.size(), "");
        for (size_t i = 0; i < pos_no_orgasm.size(); ++i) {
            const bool orgasm_expected = pos_no_orgasm[i] == 0;
            std::vector<std::string> mods;
            if (orgasm_expected)
                mods.push_back("_pleasure_");
            if (orgasm_expected && i == 0 && (HasTag(tags, "spanking") || HasTag(tags, "whipping")))
                mods.push_back("_pain_");
            std::ostringstream oss;
            for (size_t m = 0; m < mods.size(); ++m) {
                if (m)
                    oss << ',';
                oss << mods[m];
            }
            out_csv_per_pos[i] = oss.str();
        }
    }

    // After LoadAnimJson: orgasm_expected and speaking defaults for whatever the animation's file left unset.
    void ApplyInferredDefaults(AnimRow& row, const std::optional<std::vector<int>>& orgasm_file,
        std::vector<char>& speaking_from_file)
    {
        std::unordered_set<std::string> tagset(row.tags.begin(), row.tags.end());
        auto orgasm = InferOrgasmExpected(row.position_count, row.pos_genders, tagset, orgasm_file);
        row.pos_no_orgasm.resize(orgasm.size());
        for (size_t i = 0; i < orgasm.size(); ++i)
            row.pos_no_orgasm[i] = 1 - orgasm[i];

        // Prefer resolved SNSL stage-1 tags (including empty []) over SexLab tags.
        std::unordered_set<std::string> tags_for_infer;
        if (row.stage_tags.contains(1)) {
            const auto& t = row.stage_tags[1];
            tags_for_infer.insert(t.begin(), t.end());
        } else {
            tags_for_infer = tagset;
        }

        std::vector<std::string> inferred;
        InferSpeakingModifiers(row.pos_no_orgasm, tags_for_infer, inferred);
        if (row.pos_speaking_modifiers.size() < orgasm.size())
            row.pos_speaking_modifiers.resize(orgasm.size());
        if (speaking_from_file.size() < orgasm.size())
            speaking_from_file.resize(orgasm.size(), 0);
        for (size_t i = 0; i < orgasm.size(); ++i) {
            if (!speaking_from_file[i] && i < inferred.size())
                row.pos_speaking_modifiers[i] = inferred[i];
        }
        if (row.stage_count >= 1)
            row.stage_speaking[1] = row.pos_speaking_modifiers;

        // Fill in inferred speaking for stages 2+ that weren't authored/resolved
        // by ApplyAnimJsonToRow (climax stages otherwise stay blank).
        for (int s = 2; s <= row.stage_count; ++s) {
            if (row.stage_speaking.contains(s))
                continue;
            std::unordered_set<std::string> tags_for_infer_s;
            if (row.stage_tags.contains(s)) {
                const auto& t = row.stage_tags[s];
                tags_for_infer_s.insert(t.begin(), t.end());
            } else {
                tags_for_infer_s = tagset;
            }
            std::vector<std::string> inferred_s;
            InferSpeakingModifiers(row.pos_no_orgasm, tags_for_infer_s, inferred_s);
            row.stage_speaking[s] = inferred_s;
        }

        if (row.pos_clothed.size() < orgasm.size())
            row.pos_clothed.resize(orgasm.size(), 0);
    }

    namespace
    {
        // Caller holds g_mutex. PushAnim skips unchanged rows, and a load doesn't re-sync, so rows stored before
        // HasMutualFemaleTag still say position 1 is not expected. Fix those once; a saved orgasm_expected stays.
        void ReinferMutualRowsLocked()
        {
            int changed = 0;
            for (auto& [reg, row] : g_rows) {
                if (row.position_count != 2 || row.pos_genders.size() < 2 || row.pos_no_orgasm.size() < 2 ||
                    row.pos_no_orgasm[1] != 1 || row.pos_genders[1] % 2 != 1) {
                    continue;
                }
                const std::unordered_set<std::string> tagset(row.tags.begin(), row.tags.end());
                if (!HasMutualFemaleTag(tagset)) {
                    continue;
                }
                AnimRow fresh = row;
                fresh.pos_speaking_modifiers.clear();
                fresh.stage_speaking.clear();
                std::optional<std::vector<int>> orgasm_file;
                std::vector<char> speaking_from_file;
                LoadAnimJson(fresh.registry, fresh.name, fresh, orgasm_file, &speaking_from_file);
                if (orgasm_file && static_cast<int>(orgasm_file->size()) == fresh.position_count) {
                    continue;
                }
                ApplyInferredDefaults(fresh, orgasm_file, speaking_from_file);
                row.pos_no_orgasm = std::move(fresh.pos_no_orgasm);
                row.pos_speaking_modifiers = std::move(fresh.pos_speaking_modifiers);
                row.stage_speaking = std::move(fresh.stage_speaking);
                UpsertRowLocked(row);
                ++changed;
            }
            webui_log::info("AnimationDB: position 1 orgasm re-inferred on {} mutual rows", changed);
        }
    }

    bool Open()
    {
        std::lock_guard lock(g_mutex);
        if (g_db)
            return true;
        auto path = PluginDataDir() / "animationdb.sql";
        std::error_code ec;
        std::filesystem::create_directories(path.parent_path(), ec);
        if (sqlite3_open(path.string().c_str(), &g_db) != SQLITE_OK) {
            webui_log::error("AnimationDB: failed to open {}", path.string());
            g_db = nullptr;
            return false;
        }
        if (!MigrateSchema()) {
            sqlite3_close(g_db);
            g_db = nullptr;
            return false;
        }
        LoadAllRowsLocked();
        webui_log::info("AnimationDB: opened {} ({} rows)", path.string(), g_rows.size());
        LoadSynonyms();
        ReinferMutualRowsLocked();
        return true;
    }

    void Close()
    {
        std::lock_guard lock(g_mutex);
        if (g_db) {
            sqlite3_close(g_db);
            g_db = nullptr;
        }
        g_rows.clear();
        g_tag_to_regs.clear();
    }

    bool IsOpen()
    {
        std::lock_guard lock(g_mutex);
        return g_db != nullptr;
    }

    std::int64_t BeginSync(bool force_rebuild)
    {
        std::lock_guard lock(g_mutex);
        if (!g_db && !Open())
            return 0;
        g_force_rebuild = force_rebuild;
        g_sync_gen += 1;
        g_sync_collisions = 0;
        g_sync_upsert_failures = 0;
        g_sync_pending.clear();
        if (g_force_rebuild) {
            // Only the Papyrus registry walks call this (SexLab AE with AnimEngine off, P+ with the SLSB registry off;
            // the C++ loaders use ReplaceRegistryRows), so the walk owns the whole table, loader rows from another
            // profile sharing this DB included.
            Exec("DELETE FROM animations");
            Exec("DELETE FROM animation_tags");
            Exec("DELETE FROM anim_playback");
            g_playback_cache.clear();
            g_rows.clear();
            g_tag_to_regs.clear();
        }
        webui_log::info("AnimationDB: BeginSync gen={} force={}", g_sync_gen, force_rebuild);
        return g_sync_gen;
    }

    bool PushAnim(const nlohmann::json& anim)
    {
        std::lock_guard lock(g_mutex);
        if (!g_db)
            return false;

        auto get_str = [&](const char* k) -> std::string {
            if (anim.contains(k) && anim[k].is_string())
                return ToLower(anim[k].get<std::string>());
            return {};
        };
        auto get_int = [&](const char* k, int def = 0) {
            if (!anim.contains(k))
                return def;
            if (anim[k].is_number_integer())
                return anim[k].get<int>();
            if (anim[k].is_number())
                return static_cast<int>(anim[k].get<double>());
            if (anim[k].is_boolean())
                return anim[k].get<bool>() ? 1 : 0;
            return def;
        };

        AnimRow row;
        row.registry = get_str("_registry");
        if (row.registry.empty())
            row.registry = get_str("registry");
        if (row.registry.empty())
            return false;
        // SexLab P+ rows ("_case":1): the registry is a case-sensitive scene id (NanoID). Keep its case as the key
        // and as the value handed back to Papyrus (GetAnimationByRegistry, SexlabRegistry). 1.6x registrars stay
        // lowercased, as before.
        if (get_int("_case") == 1 && anim.contains("_registry") && anim["_registry"].is_string())
            row.registry = anim["_registry"].get<std::string>();
        // Human-facing name keeps SexLab casing (UI + animations/(name).json)
        if (anim.contains("_name") && anim["_name"].is_string())
            row.name = anim["_name"].get<std::string>();
        else if (anim.contains("name") && anim["name"].is_string())
            row.name = anim["name"].get<std::string>();
        // Keeps its case: it is a filename stem (SlsbLoader: SLAL id from the scene's first event).
        if (anim.contains("_anim_file") && anim["_anim_file"].is_string())
            row.anim_file = anim["_anim_file"].get<std::string>();

        row.enabled = get_int("_enabled", get_int("enabled", 1));
        row.source = get_int("_source", get_int("source", 0));
        row.position_count = get_int("_position_count", get_int("position_count", 0));
        row.stage_count = get_int("_stage_count", get_int("stage_count", 0));
        row.males = get_int("_males", get_int("males", 0));
        row.females = get_int("_females", get_int("females", 0));
        row.male_creatures = get_int("_male_creatures", get_int("male_creatures", 0));
        row.female_creatures = get_int("_female_creatures", get_int("female_creatures", 0));
        row.has_creature = get_int("_has_creature", get_int("has_creature", 0));
        row.race_type = get_str("_race_type");
        if (row.race_type.empty())
            row.race_type = get_str("race_type");

        if (anim.contains("_pos_genders"))
            row.pos_genders = JsonToVecInt(anim["_pos_genders"]);
        else if (anim.contains("pos_genders"))
            row.pos_genders = JsonToVecInt(anim["pos_genders"]);
        if (anim.contains("_pos_any_sex") && anim["_pos_any_sex"].is_array())
            row.pos_any_sex = JsonToVecInt(anim["_pos_any_sex"]);

        if (anim.contains("_pos_race_keys"))
            row.pos_race_keys = JsonToVecStr(anim["_pos_race_keys"]);
        else if (anim.contains("pos_race_keys"))
            row.pos_race_keys = JsonToVecStr(anim["pos_race_keys"]);

        if (anim.contains("_tags") && anim["_tags"].is_array())
            row.tags = JsonToVecStr(anim["_tags"]);
        else if (anim.contains("tags") && anim["tags"].is_array())
            row.tags = JsonToVecStr(anim["tags"]);
        else if (anim.contains("_tags") && anim["_tags"].is_string())
            row.tags = SplitCsv(anim["_tags"].get<std::string>());
        // Before the unchanged-row check: stored rows already carry the derived tags.
        ApplyDerivedTagsLocked(row);

        // Same registry already pushed this sync: later row overwrites the earlier one.
        {
            auto dup = g_rows.find(row.registry);
            if (dup != g_rows.end() && dup->second.sync_gen == g_sync_gen) {
                if (++g_sync_collisions <= 20)
                    webui_log::warn("AnimationDB: duplicate registry '{}' in sync (kept '{}', replaced '{}')",
                        row.registry, row.name, dup->second.name);
            }
        }

        // skip if unchanged and not force
        if (!g_force_rebuild) {
            auto it = g_rows.find(row.registry);
            if (it != g_rows.end()) {
                // still touch sync_gen
                // anim_file: rows stored before it existed reload their anidata once.
                bool same = it->second.source == row.source && it->second.name == row.name &&
                            it->second.anim_file == row.anim_file &&
                            it->second.tags == row.tags &&
                            it->second.pos_genders == row.pos_genders &&
                            it->second.pos_any_sex == row.pos_any_sex &&
                            it->second.position_count == row.position_count &&
                            it->second.enabled == row.enabled;
                if (same) {
                    it->second.sync_gen = g_sync_gen;
                    UpsertRowLocked(it->second);
                    return true;
                }
            }
        }

        std::optional<std::vector<int>> orgasm_file;
        std::vector<char> speaking_from_file;
        LoadAnimJson(row.registry, row.name, row, orgasm_file, &speaking_from_file);
        ApplyInferredDefaults(row, orgasm_file, speaking_from_file);

        row.sync_gen = g_sync_gen;
        UpsertRowLocked(row);
        return true;
    }

    namespace
    {
        constexpr std::size_t kSyncFlushRows = 64;

        // One transaction per flush: without it every row's upsert and tag writes each sync to disk.
        void FlushSyncRowsLocked()
        {
            if (g_db && !g_sync_pending.empty()) {
                // A registry loader may hold its own transaction open between chunks.
                const bool own_transaction = sqlite3_get_autocommit(g_db) != 0;
                if (own_transaction)
                    Exec("BEGIN");
                for (const auto& row : g_sync_pending)
                    PushAnim(row);
                if (own_transaction)
                    Exec("COMMIT");
            }
            g_sync_pending.clear();
        }
    }

    void QueueSyncRow(nlohmann::json row)
    {
        std::lock_guard lock(g_mutex);
        g_sync_pending.push_back(std::move(row));
        if (g_sync_pending.size() >= kSyncFlushRows)
            FlushSyncRowsLocked();
    }

    bool EndSync()
    {
        std::lock_guard lock(g_mutex);
        if (!g_db)
            return false;
        FlushSyncRowsLocked();
        sqlite3_stmt* stmt = nullptr;
        // The Papyrus walk owns the table (see BeginSync): rows it did not push this sync go, SLAL rows included.
        if (sqlite3_prepare_v2(g_db, "DELETE FROM animations WHERE sync_gen != ?", -1, &stmt, nullptr) ==
            SQLITE_OK) {
            sqlite3_bind_int64(stmt, 1, g_sync_gen);
            sqlite3_step(stmt);
            sqlite3_finalize(stmt);
        }
        Exec("DELETE FROM animation_tags WHERE registry NOT IN (SELECT registry FROM animations)");
        LoadAllRowsLocked();
        webui_log::info("AnimationDB: EndSync gen={} rows={} duplicate_registries={} upsert_failures={}",
            g_sync_gen, g_rows.size(), g_sync_collisions, g_sync_upsert_failures);
        LoadSynonyms();
        return true;
    }

    std::vector<AnimRow> QueryTopNAnims(const FilterSpec& spec, int n)
    {
        SNSL_PROF("animdb.query_top_n_anims");
        std::lock_guard lock(g_mutex);
        const auto ex = ExpandSpecTagsLocked(spec);
        std::vector<AnimRow> out;
        std::vector<AnimRow> preferred;
        for (const auto& [reg, row] : g_rows) {
            if (!MatchesFilter(row, spec, ex))
                continue;
            if (!ex.prefer.empty()) {
                std::unordered_set<std::string> tagset(row.tags.begin(), row.tags.end());
                if (HasAnyOf(tagset, ex.prefer))
                    preferred.push_back(row);
            }
            out.push_back(row);
        }
        // tags_prefer is soft: narrow to the preferred rows only when there are some.
        if (!preferred.empty())
            out = std::move(preferred);
        static std::mt19937 rng{ std::random_device{}() };
        if (spec.rank) {
            // Shuffle first so the stable sort leaves rows equal on every key in random order.
            std::shuffle(out.begin(), out.end(), rng);
            struct Key
            {
                int described;
                int tier;
                int plays;
            };
            std::vector<std::pair<Key, size_t>> keys;
            keys.reserve(out.size());
            for (size_t i = 0; i < out.size(); ++i) {
                const auto pc = g_play_counts.find(ToLower(out[i].registry));
                keys.push_back({ { RowHasAnyDescription(out[i]) ? 1 : 0, RankGenderTier(out[i], spec.rank_pos_genders, spec.intersex),
                                     pc != g_play_counts.end() ? pc->second : 0 },
                    i });
            }
            // Rows whose positions don't fit the cast's genders (tier 2) go when any row fits: P+ pickers take
            // one of the top N at random, so a misfit left in the list gets played (2026-11-11: a female solo
            // got B_B_MKneelMast1 / B_B_MLayMast1). None fit: keep them all as the fallback.
            if (!spec.rank_pos_genders.empty() &&
                std::any_of(keys.begin(), keys.end(), [](const auto& k) { return k.first.tier < 2; })) {
                const auto before = keys.size();
                std::erase_if(keys, [](const auto& k) { return k.first.tier >= 2; });
                if (keys.size() != before)
                    webui_log::info("AnimationDB: rank dropped {} rows that don't fit the cast genders",
                        before - keys.size());
            }
            // An automatic pick plays a described animation whenever one fits (2026-12-13): the same top-N random
            // pick left undescribed rows in reach (fdThreesome). None described: keep them all.
            if (std::any_of(keys.begin(), keys.end(), [](const auto& k) { return k.first.described == 1; })) {
                const auto before = keys.size();
                std::erase_if(keys, [](const auto& k) { return k.first.described == 0; });
                if (keys.size() != before)
                    webui_log::info("AnimationDB: rank dropped {} undescribed rows", before - keys.size());
            }
            std::stable_sort(keys.begin(), keys.end(), [](const auto& a, const auto& b) {
                if (a.first.described != b.first.described)
                    return a.first.described > b.first.described;
                if (a.first.tier != b.first.tier)
                    return a.first.tier < b.first.tier;
                return a.first.plays < b.first.plays;
            });
            std::vector<AnimRow> ranked;
            ranked.reserve(out.size());
            for (const auto& [_, i] : keys)
                ranked.push_back(std::move(out[i]));
            out = std::move(ranked);
        } else if (spec.shuffle) {
            std::shuffle(out.begin(), out.end(), rng);
        } else {
            std::sort(out.begin(), out.end(),
                [](const AnimRow& a, const AnimRow& b) { return a.registry < b.registry; });
        }
        if (n > 0 && static_cast<int>(out.size()) > n)
            out.resize(static_cast<size_t>(n));
        return out;
    }

    std::vector<TagCount> QueryTopNTags(const FilterSpec& spec, int n)
    {
        SNSL_PROF("animdb.query_top_n_tags");
        auto anims = QueryTopNAnims(spec, 0);
        std::unordered_map<std::string, int> counts;
        for (const auto& row : anims) {
            for (const auto& tag : row.tags)
                counts[tag] += 1;
        }
        std::vector<TagCount> out;
        out.reserve(counts.size());
        for (const auto& [tag, c] : counts)
            out.push_back({tag, c});
        std::sort(out.begin(), out.end(), [](const TagCount& a, const TagCount& b) {
            if (a.count != b.count)
                return a.count > b.count;
            return a.tag < b.tag;
        });
        if (n > 0 && static_cast<int>(out.size()) > n)
            out.resize(static_cast<size_t>(n));
        return out;
    }

    int TotalEnabledCount()
    {
        std::lock_guard lock(g_mutex);
        int n = 0;
        for (const auto& [_, row] : g_rows) {
            if (row.enabled)
                ++n;
        }
        return n;
    }

    int TotalCount()
    {
        std::lock_guard lock(g_mutex);
        return static_cast<int>(g_rows.size());
    }

    std::vector<AnimatorCount> AnimatorCounts()
    {
        std::unordered_map<std::string, AnimatorCount> groups; // key: lowercased first word
        {
            std::lock_guard lock(g_mutex);
            for (const auto& [reg, row] : g_rows) {
                const std::string& src = row.name.empty() ? reg : row.name;
                const auto b = src.find_first_not_of(" \t");
                std::string word = b == std::string::npos ? std::string("(unnamed)")
                                                          : src.substr(b, src.find_first_of(" \t", b) - b);
                auto& g = groups[ToLower(word)];
                if (g.animator.empty())
                    g.animator = word;
                ++g.total;
                if (RowHasAnyDescription(row))
                    ++g.described;
            }
        }
        std::vector<AnimatorCount> out;
        AnimatorCount other{ "Other" };
        for (auto& [_, g] : groups) {
            if (g.total > 1) {
                out.push_back(std::move(g));
            } else {
                other.total += g.total;
                other.described += g.described;
            }
        }
        std::sort(out.begin(), out.end(), [](const AnimatorCount& a, const AnimatorCount& b) {
            return a.total != b.total ? a.total > b.total : ToLower(a.animator) < ToLower(b.animator);
        });
        if (other.total > 0)
            out.push_back(std::move(other));
        return out;
    }

    // Caller holds g_mutex. Exact key first (SexLab P+ ids keep their case), then the lowercased 1.6x key.
    static std::unordered_map<std::string, AnimRow>::iterator FindRowLocked(const std::string& registry)
    {
        auto it = g_rows.find(registry);
        if (it != g_rows.end())
            return it;
        return g_rows.find(ToLower(registry));
    }

    bool IsFavorite(const std::string& registry)
    {
        std::lock_guard lock(g_mutex);
        return g_favorites.count(ToLower(registry)) > 0;
    }

    bool SetFavorite(const std::string& registry, bool favorite)
    {
        std::lock_guard lock(g_mutex);
        if (!g_db)
            return false;
        const std::string reg = ToLower(registry);
        if (reg.empty())
            return false;
        sqlite3_stmt* stmt = nullptr;
        const char* sql = favorite ? "INSERT OR IGNORE INTO favorites(registry) VALUES(?)"
                                   : "DELETE FROM favorites WHERE registry=?";
        if (sqlite3_prepare_v2(g_db, sql, -1, &stmt, nullptr) != SQLITE_OK)
            return false;
        sqlite3_bind_text(stmt, 1, reg.c_str(), -1, SQLITE_TRANSIENT);
        const bool ok = sqlite3_step(stmt) == SQLITE_DONE;
        sqlite3_finalize(stmt);
        if (ok) {
            if (favorite)
                g_favorites.insert(reg);
            else
                g_favorites.erase(reg);
        }
        return ok;
    }

    int PlayCount(const std::string& registry)
    {
        std::lock_guard lock(g_mutex);
        auto it = g_play_counts.find(ToLower(registry));
        return it != g_play_counts.end() ? it->second : 0;
    }

    bool RecordPlay(const std::string& registry)
    {
        std::lock_guard lock(g_mutex);
        if (!g_db)
            return false;
        const std::string reg = ToLower(registry);
        if (reg.empty())
            return false;
        sqlite3_stmt* stmt = nullptr;
        const char* sql = "INSERT INTO play_counts(registry,count) VALUES(?,1) "
                          "ON CONFLICT(registry) DO UPDATE SET count=count+1";
        if (sqlite3_prepare_v2(g_db, sql, -1, &stmt, nullptr) != SQLITE_OK)
            return false;
        sqlite3_bind_text(stmt, 1, reg.c_str(), -1, SQLITE_TRANSIENT);
        const bool ok = sqlite3_step(stmt) == SQLITE_DONE;
        sqlite3_finalize(stmt);
        if (ok)
            ++g_play_counts[reg];
        return ok;
    }

    bool SetAnimEnabled(const std::string& registry, bool enabled)
    {
        std::lock_guard lock(g_mutex);
        if (!g_db)
            return false;
        const std::string reg = ToLower(registry);
        if (reg.empty())
            return false;
        sqlite3_stmt* stmt = nullptr;
        if (sqlite3_prepare_v2(g_db, "INSERT OR REPLACE INTO anim_enabled(registry,enabled) VALUES(?,?)", -1, &stmt,
                nullptr) != SQLITE_OK)
            return false;
        sqlite3_bind_text(stmt, 1, reg.c_str(), -1, SQLITE_TRANSIENT);
        sqlite3_bind_int(stmt, 2, enabled ? 1 : 0);
        const bool ok = sqlite3_step(stmt) == SQLITE_DONE;
        sqlite3_finalize(stmt);
        if (!ok)
            return false;
        g_anim_enabled[reg] = enabled ? 1 : 0;
        auto it = FindRowLocked(registry);
        if (it != g_rows.end() && (it->second.source == kSourceSlal || it->second.source == kSourceSlsb)) {
            it->second.enabled = enabled ? 1 : 0;
            UpsertRowLocked(it->second);
        }
        return true;
    }

    namespace
    {
        /// AnimDB key of a loader row: P+ scene ids ("_case":1) keep their case, like PushAnim.
        std::string LoaderRowKey(const nlohmann::json& r)
        {
            if (!r.contains("_registry") || !r["_registry"].is_string())
                return {};
            const std::string raw = r["_registry"].get<std::string>();
            return r.contains("_case") && r["_case"].is_number_integer() && r["_case"].get<int>() == 1 ? raw
                                                                                                         : ToLower(raw);
        }

        /// playback_sources keys are "<source>|<path>" (one stamp set per loader).
        std::string StampPrefix(int source)
        {
            return std::to_string(source) + "|";
        }

        void DeleteRegistryLocked(const std::string& reg)
        {
            for (const char* sql : { "DELETE FROM animations WHERE registry=?", "DELETE FROM animation_tags WHERE registry=?",
                     "DELETE FROM anim_playback WHERE registry=?" }) {
                sqlite3_stmt* stmt = nullptr;
                if (sqlite3_prepare_v2(g_db, sql, -1, &stmt, nullptr) == SQLITE_OK) {
                    sqlite3_bind_text(stmt, 1, reg.c_str(), -1, SQLITE_TRANSIENT);
                    sqlite3_step(stmt);
                    sqlite3_finalize(stmt);
                }
            }
        }
    }

    int PlaybackData::NodeIndex(const std::string& id) const
    {
        for (std::size_t i = 0; i < nodes.size(); ++i) {
            if (nodes[i].id == id)
                return static_cast<int>(i);
        }
        return -1;
    }

    int ReplaceRegistryRows(int source, const std::vector<nlohmann::json>& rows, const std::vector<PlaybackRow>& playback,
        bool force)
    {
        SNSL_PROF("animdb.replace_registry_rows");
        {
            std::lock_guard lock(g_mutex);
            if (!g_db)
                return 0;
            Exec("BEGIN");
        }
        std::unordered_set<std::string> keep;
        int stored = 0;
        // Chunked so Papyrus / WebUI readers wait for at most one chunk, not the whole load.
        constexpr std::size_t kChunk = 64;
        for (std::size_t i = 0; i < rows.size(); i += kChunk) {
            std::lock_guard lock(g_mutex);
            const bool saved_force = g_force_rebuild;
            g_force_rebuild = force;
            const std::size_t end = std::min(rows.size(), i + kChunk);
            for (std::size_t k = i; k < end; ++k) {
                nlohmann::json r = rows[k];
                const std::string reg = LoaderRowKey(r);
                if (reg.empty())
                    continue;
                auto en = g_anim_enabled.find(ToLower(reg));
                r["_enabled"] = en == g_anim_enabled.end() ? 1 : en->second;
                r["_source"] = source;
                if (PushAnim(r)) {
                    keep.insert(reg);
                    ++stored;
                }
            }
            g_force_rebuild = saved_force;
        }

        std::lock_guard lock(g_mutex);
        // Rows of this source whose pack is gone.
        std::vector<std::string> gone;
        for (const auto& [reg, row] : g_rows) {
            if (row.source == source && !keep.contains(reg))
                gone.push_back(reg);
        }
        for (const auto& reg : gone)
            DeleteRegistryLocked(reg);

        // This source's playback rows (and orphans); other sources keep theirs.
        sqlite3_stmt* dstmt = nullptr;
        if (sqlite3_prepare_v2(g_db,
                "DELETE FROM anim_playback WHERE registry NOT IN (SELECT registry FROM animations WHERE source != ?)",
                -1, &dstmt, nullptr) == SQLITE_OK) {
            sqlite3_bind_int(dstmt, 1, source);
            sqlite3_step(dstmt);
            sqlite3_finalize(dstmt);
        }
        sqlite3_stmt* pstmt = nullptr;
        if (sqlite3_prepare_v2(g_db,
                "INSERT OR REPLACE INTO anim_playback(registry,slal_id,pack,src_json,playback,missing_fnis,missing_hkx) "
                "VALUES(?,?,?,?,?,?,?)",
                -1, &pstmt, nullptr) == SQLITE_OK) {
            for (const auto& p : playback) {
                const std::string& reg = p.registry;
                if (!keep.contains(reg))
                    continue;
                sqlite3_reset(pstmt);
                sqlite3_bind_text(pstmt, 1, reg.c_str(), -1, SQLITE_TRANSIENT);
                sqlite3_bind_text(pstmt, 2, p.slal_id.c_str(), -1, SQLITE_TRANSIENT);
                sqlite3_bind_text(pstmt, 3, p.pack.c_str(), -1, SQLITE_TRANSIENT);
                sqlite3_bind_text(pstmt, 4, p.src_json.c_str(), -1, SQLITE_TRANSIENT);
                sqlite3_bind_text(pstmt, 5, p.json.c_str(), -1, SQLITE_TRANSIENT);
                sqlite3_bind_int(pstmt, 6, p.missing_fnis);
                sqlite3_bind_int(pstmt, 7, p.missing_hkx);
                if (sqlite3_step(pstmt) != SQLITE_DONE)
                    webui_log::warn("AnimationDB: playback upsert failed for '{}': {}", reg, sqlite3_errmsg(g_db));
            }
            sqlite3_finalize(pstmt);
        }
        Exec("COMMIT");
        g_playback_cache.clear();
        LoadAllRowsLocked();
        webui_log::info("AnimationDB: {} rows stored={} removed={} playback={} total_rows={}",
            source == kSourceSlsb ? "SLSB" : "SLAL", stored, gone.size(), playback.size(), g_rows.size());
        LoadSynonyms();
        return stored;
    }

    int DropRowsExceptSource(int source)
    {
        std::lock_guard lock(g_mutex);
        if (!g_db)
            return 0;
        int n = 0;
        for (const auto& [reg, row] : g_rows) {
            if (row.source != source)
                ++n;
        }
        if (n == 0)
            return 0;
        sqlite3_stmt* stmt = nullptr;
        if (sqlite3_prepare_v2(g_db, "DELETE FROM animations WHERE source IS NULL OR source != ?", -1, &stmt, nullptr) ==
            SQLITE_OK) {
            sqlite3_bind_int(stmt, 1, source);
            sqlite3_step(stmt);
            sqlite3_finalize(stmt);
        }
        Exec("DELETE FROM animation_tags WHERE registry NOT IN (SELECT registry FROM animations)");
        Exec("DELETE FROM anim_playback WHERE registry NOT IN (SELECT registry FROM animations)");
        g_playback_cache.clear();
        LoadAllRowsLocked();
        webui_log::info("AnimationDB: dropped {} rows of other sources (kept source {}); rows={}", n, source, g_rows.size());
        return n;
    }

    std::unordered_map<std::string, std::string> GetSourceStamps(int source)
    {
        std::lock_guard lock(g_mutex);
        std::unordered_map<std::string, std::string> out;
        if (!g_db)
            return out;
        const std::string prefix = StampPrefix(source);
        sqlite3_stmt* stmt = nullptr;
        if (sqlite3_prepare_v2(g_db, "SELECT path,stamp FROM playback_sources", -1, &stmt, nullptr) == SQLITE_OK) {
            while (sqlite3_step(stmt) == SQLITE_ROW) {
                const unsigned char* p = sqlite3_column_text(stmt, 0);
                const unsigned char* s = sqlite3_column_text(stmt, 1);
                if (!p)
                    continue;
                std::string path = reinterpret_cast<const char*>(p);
                if (path.starts_with(prefix))
                    out[path.substr(prefix.size())] = s ? reinterpret_cast<const char*>(s) : "";
            }
            sqlite3_finalize(stmt);
        }
        return out;
    }

    void SetSourceStamps(int source, const std::unordered_map<std::string, std::string>& stamps)
    {
        std::lock_guard lock(g_mutex);
        if (!g_db)
            return;
        const std::string prefix = StampPrefix(source);
        Exec("BEGIN");
        sqlite3_stmt* stmt = nullptr;
        // This source's stamps, plus rows written before the "<source>|" prefix.
        if (sqlite3_prepare_v2(g_db, "DELETE FROM playback_sources WHERE substr(path,1,?)=? OR instr(path,'|')=0", -1,
                &stmt, nullptr) == SQLITE_OK) {
            sqlite3_bind_int(stmt, 1, static_cast<int>(prefix.size()));
            sqlite3_bind_text(stmt, 2, prefix.c_str(), -1, SQLITE_TRANSIENT);
            sqlite3_step(stmt);
            sqlite3_finalize(stmt);
        }
        stmt = nullptr;
        if (sqlite3_prepare_v2(g_db, "INSERT OR REPLACE INTO playback_sources(path,stamp) VALUES(?,?)", -1, &stmt,
                nullptr) == SQLITE_OK) {
            for (const auto& [path, stamp] : stamps) {
                const std::string key = prefix + path;
                sqlite3_reset(stmt);
                sqlite3_bind_text(stmt, 1, key.c_str(), -1, SQLITE_TRANSIENT);
                sqlite3_bind_text(stmt, 2, stamp.c_str(), -1, SQLITE_TRANSIENT);
                sqlite3_step(stmt);
            }
            sqlite3_finalize(stmt);
        }
        Exec("COMMIT");
    }

    int PlaybackRowCount(int source)
    {
        std::lock_guard lock(g_mutex);
        if (!g_db)
            return 0;
        int n = 0;
        sqlite3_stmt* stmt = nullptr;
        if (sqlite3_prepare_v2(g_db,
                "SELECT COUNT(*) FROM anim_playback p JOIN animations a ON a.registry = p.registry WHERE a.source = ?", -1,
                &stmt, nullptr) == SQLITE_OK) {
            sqlite3_bind_int(stmt, 1, source);
            if (sqlite3_step(stmt) == SQLITE_ROW)
                n = sqlite3_column_int(stmt, 0);
            sqlite3_finalize(stmt);
        }
        return n;
    }

    std::string GetPlaybackJson(const std::string& registry)
    {
        std::lock_guard lock(g_mutex);
        if (!g_db)
            return {};
        std::string out;
        sqlite3_stmt* stmt = nullptr;
        if (sqlite3_prepare_v2(g_db, "SELECT playback FROM anim_playback WHERE registry=?", -1, &stmt, nullptr) ==
            SQLITE_OK) {
            // Exact key first (P+ scene ids keep their case), then lowercase (SLAL registrars).
            for (const std::string& reg : { registry, ToLower(registry) }) {
                sqlite3_reset(stmt);
                sqlite3_bind_text(stmt, 1, reg.c_str(), -1, SQLITE_TRANSIENT);
                if (sqlite3_step(stmt) == SQLITE_ROW) {
                    const unsigned char* t = sqlite3_column_text(stmt, 0);
                    if (t)
                        out = reinterpret_cast<const char*>(t);
                    break;
                }
            }
            sqlite3_finalize(stmt);
        }
        return out;
    }

    namespace
    {
        PlayStage ParsePlayStage(const nlohmann::json& js)
        {
            PlayStage s;
            s.event = js.value("event", "");
            s.hkx = js.value("hkx", "");
            s.kind = js.value("kind", "");
            s.objects = js.value("objects", std::vector<std::string>{});
            s.animvars = js.value("animvars", std::vector<std::string>{});
            s.acyclic = js.value("acyclic", false);
            s.fwd = js.value("fwd", 0.f);
            s.side = js.value("side", 0.f);
            s.up = js.value("up", 0.f);
            s.rot = js.value("rot", 0.f);
            s.silent = js.value("silent", false);
            s.open_mouth = js.value("open_mouth", false);
            s.strap_on = js.value("strap_on", false);
            s.sos = js.value("sos", 0);
            s.fnis = js.value("fnis", false);
            if (js.contains("interact") && js["interact"].is_object()) {
                const auto& ji = js["interact"];
                s.interact_site = ji.value("site", "auto");
                s.interact_target = ji.value("target", -1);
                s.interact_src = ji.value("src", "");
            }
            s.anim_obj = js.value("anim_obj", "");
            s.climax = js.value("climax", false);
            s.schlong = js.value("schlong", 0);
            s.scale = js.value("scale", 1.f);
            return s;
        }
    }

    std::optional<PlaybackData> GetPlayback(const std::string& registry)
    {
        {
            std::lock_guard lock(g_mutex);
            auto it = g_playback_cache.find(registry);
            if (it != g_playback_cache.end())
                return it->second;
        }
        const std::string text = GetPlaybackJson(registry);
        if (text.empty())
            return std::nullopt;
        PlaybackData d;
        try {
            const auto j = nlohmann::json::parse(text);
            const int v = j.value("v", 1);
            d.registry = registry;
            d.format = j.value("format", "slal");
            d.slal_id = j.contains("scene_id") ? j.value("scene_id", "") : j.value("slal_id", "");
            d.pack = j.value("pack", "");
            d.name = j.value("name", "");
            d.sound = j.value("sound", "");
            d.creature_race = j.value("creature_race", "");
            d.stage_count = j.value("stage_count", 0);
            d.missing_fnis = j.value("missing_fnis", 0);
            d.missing_hkx = j.value("missing_hkx", 0);
            if (v >= 2) {
                d.root = j.value("root", "");
                for (const auto& jn : j.value("nodes", nlohmann::json::array())) {
                    PlayNode n;
                    n.id = jn.value("id", "");
                    n.n = jn.value("n", 0);
                    n.dest = jn.value("dest", std::vector<std::string>{});
                    n.tags = jn.value("tags", std::vector<std::string>{});
                    n.fixed_len = jn.value("fixed_len", 0.f);
                    n.timer = jn.value("timer", 0.f);
                    n.sound = jn.value("sound", "");
                    d.nodes.push_back(std::move(n));
                }
                if (j.contains("furniture") && j["furniture"].is_object()) {
                    const auto off = j["furniture"].value("offset", std::vector<float>{});
                    for (std::size_t i = 0; i < 4 && i < off.size(); ++i)
                        d.furniture_offset[i] = off[i];
                }
            } else {
                // v1 (checkpoint 01 blobs): stages{"n":{timer,sound}} → linear graph.
                std::unordered_map<int, nlohmann::json> extra;
                if (j.contains("stages") && j["stages"].is_object()) {
                    for (const auto& [k, val] : j["stages"].items())
                        extra[std::atoi(k.c_str())] = val;
                }
                for (int n = 1; n <= d.stage_count; ++n) {
                    PlayNode node;
                    node.id = std::to_string(n);
                    node.n = n;
                    if (n < d.stage_count)
                        node.dest.push_back(std::to_string(n + 1));
                    if (auto it = extra.find(n); it != extra.end()) {
                        node.timer = it->second.value("timer", 0.f);
                        node.sound = it->second.value("sound", "");
                    }
                    d.nodes.push_back(std::move(node));
                }
                d.root = d.stage_count > 0 ? "1" : "";
            }
            if (d.stage_count == 0)
                d.stage_count = static_cast<int>(d.nodes.size());
            for (const auto& jp : j.value("positions", nlohmann::json::array())) {
                PlayPosition p;
                p.type = jp.value("type", "");
                p.gender = jp.value("gender", 0);
                p.futa = jp.value("futa", false);
                p.race = jp.value("race", "");
                p.add_cum = jp.value("add_cum", -1);
                for (const auto& js : jp.value("stages", nlohmann::json::array()))
                    p.stages.push_back(ParsePlayStage(js));
                d.positions.push_back(std::move(p));
            }
        } catch (const std::exception& e) {
            webui_log::warn("AnimationDB: bad playback json for '{}': {}", registry, e.what());
            return std::nullopt;
        }
        std::lock_guard lock(g_mutex);
        g_playback_cache[registry] = d;
        return d;
    }

    std::optional<AnimRow> GetByRegistry(const std::string& registry)
    {
        std::lock_guard lock(g_mutex);
        auto it = FindRowLocked(registry);
        if (it == g_rows.end())
            return std::nullopt;
        return it->second;
    }

    std::string GetStageDescription(const std::string& registry, int stage)
    {
        SNSL_PROF("animdb.get_stage_description");
        // Look up under the lock without copying the whole AnimRow (4 maps + 6 vectors).
        std::lock_guard lock(g_mutex);
        auto row = FindRowLocked(registry);
        if (row == g_rows.end())
            return {};
        auto it = row->second.stage_descriptions.find(stage);
        if (it == row->second.stage_descriptions.end())
            return {};
        return it->second;
    }

    std::vector<std::string> GetAllStageDescriptions(const std::string& registry, int stage_count)
    {
        std::vector<std::string> out;
        if (stage_count < 1)
            return out;
        out.resize(static_cast<size_t>(stage_count));
        std::lock_guard lock(g_mutex);
        auto row = FindRowLocked(registry);
        if (row == g_rows.end())
            return out;
        const auto& sd = row->second.stage_descriptions;
        // Raw per-stage templates, exactly what GetStageDescription returns (no carry-forward).
        for (int s = 1; s <= stage_count; ++s) {
            auto it = sd.find(s);
            if (it != sd.end())
                out[static_cast<size_t>(s - 1)] = it->second;
        }
        return out;
    }

    std::string GetTransition(const std::string& registry, int from_stage, int to_stage)
    {
        std::lock_guard lock(g_mutex);
        auto row = FindRowLocked(registry);
        if (row == g_rows.end() || !row->second.transitions.is_object())
            return {};
        const std::string key = std::to_string(from_stage) + "-" + std::to_string(to_stage);
        auto it = row->second.transitions.find(key);
        if (it == row->second.transitions.end() || !it->is_string())
            return {};
        return it->get<std::string>();
    }

    std::string SubstituteActors(const std::string& desc, const std::vector<std::string>& actor_names)
    {
        SNSL_PROF("animdb.substitute_actors");
        std::string out = desc;
        for (size_t i = 0; i < actor_names.size(); ++i) {
            std::string token = "{{sl.actors." + std::to_string(i) + "}}";
            size_t pos = 0;
            while ((pos = out.find(token, pos)) != std::string::npos) {
                out.replace(pos, token.size(), actor_names[i]);
                pos += actor_names[i].size();
            }
        }
        return out;
    }

    bool SaveAnimLocal(const std::string& registry, const nlohmann::json& payload)
    {
        std::lock_guard lock(g_mutex);
        if (!g_db)
            return false;
        auto it = FindRowLocked(registry);
        if (it == g_rows.end())
            return false;

        AnimRow& row = it->second;
        auto local_dir = PluginDataDir() / "animations" / "_local_";
        std::error_code ec;
        std::filesystem::create_directories(local_dir, ec);

        // Schema 3.0: write by registrar name, not display name.
        const std::string fname = row.registry + ".json";
        nlohmann::json file = nlohmann::json::object();
        auto path = local_dir / fname;
        if (std::filesystem::exists(path)) {
            try {
                std::ifstream in(path);
                file = nlohmann::json::parse(in);
                if (!file.is_object())
                    file = nlohmann::json::object();
            } catch (...) {
                file = nlohmann::json::object();
            }
        }

        nlohmann::json payload_l;
        if (!LowerKeyObject(payload, payload_l, "SaveAnimLocal:" + row.registry))
            payload_l = payload; // fall through with original keys if conflict

        file["version"] = "3.0";
        if (payload_l.contains("creator") && payload_l["creator"].is_string()) {
            file["creator"] = payload_l["creator"];
            row.creator = payload_l["creator"].get<std::string>();
        }

        auto apply_stage_desc = [&](int stage, const std::string& desc) {
            if (stage < 1)
                return;
            nlohmann::json stage_obj = nlohmann::json::object();
            if (file.contains("stage " + std::to_string(stage)) &&
                file["stage " + std::to_string(stage)].is_object()) {
                stage_obj = file["stage " + std::to_string(stage)];
                // Drop legacy per-stage version.
                nlohmann::json cleaned = nlohmann::json::object();
                for (auto sit = stage_obj.begin(); sit != stage_obj.end(); ++sit) {
                    if (ToLower(sit.key()) == "version")
                        continue;
                    cleaned[sit.key()] = sit.value();
                }
                stage_obj = std::move(cleaned);
            }
            stage_obj["description"] = desc;
            file["stage " + std::to_string(stage)] = stage_obj;
            row.stage_descriptions[stage] = desc;
        };

        if (payload_l.contains("stage_descriptions") && payload_l["stage_descriptions"].is_object()) {
            for (auto it2 = payload_l["stage_descriptions"].begin();
                 it2 != payload_l["stage_descriptions"].end(); ++it2) {
                int stage = 0;
                try {
                    stage = std::stoi(it2.key());
                } catch (...) {
                    continue;
                }
                std::string desc = it2.value().is_string() ? it2.value().get<std::string>() : "";
                apply_stage_desc(stage, desc);
            }
        }

        // Also accept canonical "stage N" keys on the payload.
        for (auto it2 = payload_l.begin(); it2 != payload_l.end(); ++it2) {
            int stage = 0;
            if (!ParseStageKey(it2.key(), stage))
                continue;
            std::string desc;
            if (it2.value().is_string()) {
                desc = it2.value().get<std::string>();
            } else if (it2.value().is_object()) {
                nlohmann::json st;
                if (LowerKeyObject(it2.value(), st, row.registry + " save stage")) {
                    if (st.contains("description") && st["description"].is_string())
                        desc = st["description"].get<std::string>();
                    // Merge other stage fields (speaking/clothed/tags) without version.
                    nlohmann::json stage_obj = nlohmann::json::object();
                    if (file.contains("stage " + std::to_string(stage)) &&
                        file["stage " + std::to_string(stage)].is_object())
                        stage_obj = file["stage " + std::to_string(stage)];
                    if (!desc.empty() || (st.contains("description")))
                        stage_obj["description"] = desc;
                    if (st.contains("speaking_modifiers"))
                        stage_obj["speaking_modifiers"] =
                            SpeakingCsvToNestedJson(
                                ParseSpeakingModifiersValue(st["speaking_modifiers"])
                                    .value_or(std::vector<std::string>{}));
                    if (st.contains("clothed"))
                        stage_obj["clothed"] = st["clothed"];
                    if (st.contains("tags"))
                        stage_obj["tags"] = st["tags"];
                    stage_obj.erase("version");
                    file["stage " + std::to_string(stage)] = stage_obj;
                    if (!desc.empty() || st.contains("description"))
                        row.stage_descriptions[stage] = desc;
                    continue;
                }
            }
            apply_stage_desc(stage, desc);
        }

        if (payload_l.contains("orgasm_expected") && payload_l["orgasm_expected"].is_array()) {
            file["orgasm_expected"] = payload_l["orgasm_expected"];
            auto ov = JsonToVecInt(payload_l["orgasm_expected"]);
            if (static_cast<int>(ov.size()) == row.position_count) {
                row.pos_no_orgasm.resize(ov.size());
                for (size_t i = 0; i < ov.size(); ++i)
                    row.pos_no_orgasm[i] = 1 - ov[i];
            }
        }
        if (payload_l.contains("pos_no_orgasm") && payload_l["pos_no_orgasm"].is_array()) {
            row.pos_no_orgasm = JsonToVecInt(payload_l["pos_no_orgasm"]);
            nlohmann::json ov = nlohmann::json::array();
            for (int v : row.pos_no_orgasm)
                ov.push_back(1 - v);
            file["orgasm_expected"] = ov;
        }

        if (payload_l.contains("speaking_modifiers") && payload_l["speaking_modifiers"].is_array()) {
            auto parsed = ParseSpeakingModifiersValue(payload_l["speaking_modifiers"]);
            if (parsed) {
                file["speaking_modifiers"] = SpeakingCsvToNestedJson(*parsed);
                row.pos_speaking_modifiers = *parsed;
                if (row.stage_count >= 1)
                    row.stage_speaking[1] = *parsed;
            }
        }
        if (payload_l.contains("clothed") && payload_l["clothed"].is_array()) {
            file["clothed"] = payload_l["clothed"];
            row.pos_clothed = JsonToVecInt(payload_l["clothed"]);
            for (int& v : row.pos_clothed)
                v = v ? 1 : 0;
            if (row.stage_count >= 1)
                row.stage_clothed[1] = row.pos_clothed;
        }
        if (payload_l.contains("tags") && payload_l["tags"].is_array()) {
            file["tags"] = payload_l["tags"];
            row.file_tags = JsonToVecStr(payload_l["tags"]);
            if (row.stage_count >= 1)
                row.stage_tags[1] = row.file_tags;
        }
        if (payload_l.contains("transitions") && payload_l["transitions"].is_object()) {
            nlohmann::json tr = nlohmann::json::object();
            for (auto tit = payload_l["transitions"].begin(); tit != payload_l["transitions"].end(); ++tit) {
                if (tit.value().is_string())
                    tr[ToLower(tit.key())] = tit.value().get<std::string>();
            }
            file["transitions"] = tr;
            row.transitions = tr;
        }

        row.stage_has_description.assign(std::max(0, row.stage_count), 0);
        for (int s = 1; s <= row.stage_count; ++s) {
            auto sit = row.stage_descriptions.find(s);
            if (sit != row.stage_descriptions.end() && !sit->second.empty())
                row.stage_has_description[s - 1] = 1;
        }

        // Rebuild stage keys canonically without per-stage version.
        {
            nlohmann::json stages_out = nlohmann::json::object();
            std::vector<std::string> drop_keys;
            for (auto fit = file.begin(); fit != file.end(); ++fit) {
                int stage = 0;
                if (!ParseStageKey(ToLower(fit.key()), stage))
                    continue;
                drop_keys.push_back(fit.key());
                if (!fit.value().is_object()) {
                    if (fit.value().is_string()) {
                        nlohmann::json o = nlohmann::json::object();
                        o["description"] = fit.value().get<std::string>();
                        stages_out["stage " + std::to_string(stage)] = o;
                    }
                    continue;
                }
                nlohmann::json cleaned = nlohmann::json::object();
                for (auto sit = fit.value().begin(); sit != fit.value().end(); ++sit) {
                    if (ToLower(sit.key()) == "version")
                        continue;
                    cleaned[ToLower(sit.key()) == "description"       ? "description"
                            : ToLower(sit.key()) == "speaking_modifiers" ? "speaking_modifiers"
                            : ToLower(sit.key()) == "clothed"           ? "clothed"
                            : ToLower(sit.key()) == "tags"              ? "tags"
                                                                         : sit.key()] = sit.value();
                }
                stages_out["stage " + std::to_string(stage)] = cleaned;
            }
            for (const auto& k : drop_keys)
                file.erase(k);
            for (auto sit = stages_out.begin(); sit != stages_out.end(); ++sit)
                file[sit.key()] = sit.value();
        }

        try {
            std::ofstream out(path);
            out << SafeDump(file, 2);
        } catch (...) {
            return false;
        }
        UpsertRowLocked(row);
        RebuildTagIndexLocked();
        webui_log::info("AnimationDB: SaveAnimLocal wrote {}", path.string());
        return true;
    }
}
