//! Finding WoW installs and telling whether the game is running.
//! Same idea the big addon managers use: Blizzard's registry key, Battle.net's
//! product.db (which lists every install path), then common folders.
use std::collections::BTreeSet;
use std::path::{Path, PathBuf};

pub fn folder_for(game: &str) -> &'static str {
    if game == "forever" { "_forever_" } else { "_retail_" }
}

fn looks_like_game_dir(p: &Path) -> bool {
    p.join("Wow.exe").is_file() || p.join("Interface").is_dir() || p.join("WTF").is_dir()
}

fn roots() -> BTreeSet<PathBuf> {
    let mut out = BTreeSet::new();
    #[cfg(windows)]
    {
        use winreg::enums::HKEY_LOCAL_MACHINE;
        use winreg::RegKey;
        let hklm = RegKey::predef(HKEY_LOCAL_MACHINE);
        for key in [
            r"SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft",
            r"SOFTWARE\Blizzard Entertainment\World of Warcraft",
        ] {
            if let Ok(k) = hklm.open_subkey(key) {
                if let Ok(p) = k.get_value::<String, _>("InstallPath") {
                    let pb = PathBuf::from(p.trim_end_matches(['\\', '/']));
                    // InstallPath usually points at …\_retail_
                    out.insert(pb.parent().map(Path::to_path_buf).unwrap_or(pb.clone()));
                    out.insert(pb);
                }
            }
        }
        for key in [
            r"SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\World of Warcraft",
            r"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\World of Warcraft",
        ] {
            if let Ok(k) = hklm.open_subkey(key) {
                if let Ok(p) = k.get_value::<String, _>("InstallLocation") { out.insert(PathBuf::from(p)); }
            }
        }
    }
    // Battle.net product.db: pull out anything that looks like a drive path.
    let pdb = std::env::var_os("ProgramData").map(PathBuf::from).unwrap_or_else(|| PathBuf::from(r"C:\ProgramData"))
        .join(r"Battle.net\Agent\product.db");
    if let Ok(bytes) = std::fs::read(&pdb) {
        let mut cur = Vec::new();
        for &b in bytes.iter().chain(std::iter::once(&0u8)) {
            if (0x20..0x7f).contains(&b) { cur.push(b); continue; }
            if cur.len() > 6 {
                let s = String::from_utf8_lossy(&cur).to_string();
                if s.len() > 3 && s.as_bytes()[1] == b':' && s.to_lowercase().contains("world of warcraft") {
                    let p = PathBuf::from(s.replace('/', "\\"));
                    out.insert(p.clone());
                    if let Some(parent) = p.parent() { out.insert(parent.to_path_buf()); }
                }
            }
            cur.clear();
        }
    }
    for d in b'C'..=b'K' {
        let drive = format!("{}:\\", d as char);
        for sub in [r"Program Files (x86)\World of Warcraft", r"Program Files\World of Warcraft", r"World of Warcraft",
                    r"Games\World of Warcraft", r"Battle.net\World of Warcraft", r"Blizzard\World of Warcraft",
                    r"Blizzard Downloads\World of Warcraft", r"Blizzard Games\World of Warcraft"] {
            out.insert(PathBuf::from(format!("{drive}{sub}")));
        }
    }
    out
}

/// Every game folder found for this game (…\_retail_ or …\_forever_).
pub fn detect(game: &str) -> Vec<String> {
    let want = folder_for(game);
    let mut found = BTreeSet::new();
    for r in roots() {
        let cand = if r.file_name().map(|n| n.eq_ignore_ascii_case(want)).unwrap_or(false) { r.clone() } else { r.join(want) };
        if looks_like_game_dir(&cand) { found.insert(cand.to_string_lossy().to_string()); }
    }
    found.into_iter().collect()
}

pub fn game_dir(game: &str) -> Option<PathBuf> {
    let s = crate::settings::load();
    if let Some(p) = s.game_dirs.get(game) {
        let pb = PathBuf::from(p);
        if pb.is_dir() { return Some(pb); }
    }
    detect(game).into_iter().next().map(PathBuf::from)
}

pub fn addons_dir(game: &str) -> Option<PathBuf> { game_dir(game).map(|g| g.join("Interface").join("AddOns")) }

/// "## Version:" from Nolvus_Guides' .toc, if installed.
pub fn installed_version(game: &str) -> Option<String> {
    toc_version(&addons_dir(game)?.join("Nolvus_Guides"))
}

/// "## Version:" from an addon folder's .toc (the one named after the folder first).
pub fn toc_version(dir: &Path) -> Option<String> {
    let name = dir.file_name()?.to_string_lossy().to_lowercase();
    let mut tocs: Vec<PathBuf> = std::fs::read_dir(dir).ok()?.flatten().map(|e| e.path())
        .filter(|p| p.extension().map(|x| x.eq_ignore_ascii_case("toc")).unwrap_or(false)).collect();
    tocs.sort_by_key(|p| (p.file_stem().map(|s| s.to_string_lossy().to_lowercase() != name).unwrap_or(true), p.clone()));
    for p in tocs {
        let text = std::fs::read_to_string(&p).ok()?;
        for line in text.lines() {
            if let Some(v) = line.trim().strip_prefix("## Version:") { return Some(v.trim().to_string()); }
        }
    }
    None
}

/// True while any WoW client process is open.
#[cfg(windows)]
pub fn is_running() -> bool {
    use windows_sys::Win32::Foundation::{CloseHandle, INVALID_HANDLE_VALUE};
    use windows_sys::Win32::System::Diagnostics::ToolHelp::{CreateToolhelp32Snapshot, Process32FirstW, Process32NextW, PROCESSENTRY32W, TH32CS_SNAPPROCESS};
    const NAMES: &[&str] = &["wow.exe", "wowt.exe", "wowb.exe", "wow-64.exe", "wowclassic.exe", "wowclassict.exe"];
    unsafe {
        let snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
        if snap == INVALID_HANDLE_VALUE { return false; }
        let mut e: PROCESSENTRY32W = std::mem::zeroed();
        e.dwSize = std::mem::size_of::<PROCESSENTRY32W>() as u32;
        let mut found = false;
        if Process32FirstW(snap, &mut e) != 0 {
            loop {
                let len = e.szExeFile.iter().position(|&c| c == 0).unwrap_or(e.szExeFile.len());
                let name = String::from_utf16_lossy(&e.szExeFile[..len]).to_lowercase();
                if NAMES.contains(&name.as_str()) { found = true; break; }
                if Process32NextW(snap, &mut e) == 0 { break; }
            }
        }
        CloseHandle(snap);
        found
    }
}
#[cfg(not(windows))]
pub fn is_running() -> bool { false }
