//! In-game feedback: the addon saves reports in NolvusDB.feedback (SavedVariables, written on /reload or
//! log out). This reads them and sends new ones to the site, which files them on the Nolvus project.
use serde_json::{json, Value};
use std::collections::BTreeSet;

#[derive(Debug, Clone, PartialEq)]
pub struct Item { pub id: String, pub kind: String, pub text: String, pub chr: String, pub ver: String, pub at: i64 }

/// The entries of `["feedback"] = { {...}, ... }` in a SavedVariables file.
pub fn parse(src: &str) -> Vec<Item> {
    let Some(start) = src.find("[\"feedback\"] = {") else { return vec![] };
    let b = src.as_bytes();
    let mut i = start + "[\"feedback\"] = {".len();
    let (mut out, mut depth, mut from) = (Vec::new(), 0i32, 0usize);
    while i < b.len() {
        match b[i] {
            b'"' => { i += 1; while i < b.len() && b[i] != b'"' { if b[i] == b'\\' { i += 1; } i += 1; } }
            b'{' => { if depth == 0 { from = i; } depth += 1; }
            b'}' => { if depth == 0 { break; } depth -= 1; if depth == 0 { if let Some(it) = entry(&src[from..=i]) { out.push(it); } } }
            _ => {}
        }
        i += 1;
    }
    out
}

fn entry(s: &str) -> Option<Item> {
    let get = |k: &str| -> Option<String> {
        let p = s.find(&format!("[\"{k}\"] = "))? + k.len() + 7;
        let r = &s[p..];
        if let Some(r) = r.strip_prefix('"') {
            let (mut v, mut it) = (String::new(), r.chars());
            while let Some(c) = it.next() {
                match c {
                    '"' => return Some(v),
                    '\\' => match it.next()? { 'n' => v.push('\n'), 't' => v.push('\t'), 'r' => {}, '\n' => v.push('\n'), o => v.push(o) },
                    c => v.push(c),
                }
            }
            None
        } else { Some(r.chars().take_while(|c| c.is_ascii_digit() || *c == '-').collect()) }
    };
    let id = get("id")?;
    if id.is_empty() || id.len() > 40 { return None; }
    Some(Item { id, kind: get("kind").unwrap_or_default(), text: get("text").unwrap_or_default(), chr: get("char").unwrap_or_default(),
        ver: get("ver").unwrap_or_default(), at: get("at").and_then(|v| v.parse().ok()).unwrap_or(0) })
}

fn sent_file() -> std::path::PathBuf { crate::paths::data_dir().join("feedback-sent.json") }

/// Sends reports the site hasn't seen yet. Remembers which ids went through.
pub async fn send_new() {
    let mut sent: BTreeSet<String> = std::fs::read(sent_file()).ok().and_then(|b| serde_json::from_slice(&b).ok()).unwrap_or_default();
    for g in crate::worker::GAMES {
        let Some(dir) = crate::wow::game_dir(g) else { continue };
        let Ok(accts) = std::fs::read_dir(dir.join("WTF").join("Account")) else { continue };
        let mut items: Vec<Value> = Vec::new();
        for a in accts.flatten() {
            let f = a.path().join("SavedVariables").join("Nolvus_Guides.lua");
            let Ok(src) = std::fs::read_to_string(&f) else { continue };
            for it in parse(&src) {
                if sent.contains(&it.id) { continue; }
                items.push(json!({ "id": it.id, "kind": it.kind, "text": it.text, "char": it.chr, "ver": it.ver, "at": it.at }));
            }
        }
        if items.is_empty() { continue; }
        items.truncate(20);
        if let Ok(r) = crate::api::post("/api/feedback", json!({ "game": g, "items": items })).await {
            for id in r["accepted"].as_array().map(|a| a.as_slice()).unwrap_or(&[]) { if let Some(s) = id.as_str() { sent.insert(s.to_string()); } }
        }
    }
    while sent.len() > 1000 { let f = sent.iter().next().cloned().unwrap(); sent.remove(&f); }
    let _ = std::fs::write(sent_file(), serde_json::to_vec(&sent).unwrap_or_default());
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn reads_saved_variables() {
        let src = "NolvusDB = {\n[\"x\"] = 1,\n[\"feedback\"] = {\n{\n[\"text\"] = \"it {broke} \\\"here\\\"\\\nline 2\",\n[\"id\"] = \"1795-12\",\n[\"kind\"] = \"bug\",\n[\"at\"] = 1795,\n[\"char\"] = \"Moa-Realm\",\n}, -- [1]\n{\n[\"id\"] = \"1796-1\",\n[\"kind\"] = \"idea\",\n[\"text\"] = \"more\",\n}, -- [2]\n},\n[\"y\"] = { [\"id\"] = \"no\" },\n}\n";
        let l = parse(src);
        assert_eq!(l.len(), 2);
        assert_eq!(l[0].text, "it {broke} \"here\"\nline 2");
        assert_eq!((l[0].id.as_str(), l[0].kind.as_str(), l[0].at, l[0].chr.as_str()), ("1795-12", "bug", 1795, "Moa-Realm"));
        assert_eq!(l[1].kind, "idea");
        assert!(parse("NolvusDB = {}").is_empty());
    }
}
