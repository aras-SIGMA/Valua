use std::fs;
use std::path::PathBuf;
use std::process::Command;
use std::time::{SystemTime, UNIX_EPOCH};

use tauri::{AppHandle, Manager};
use valua_hpp_core::{HppCalculator, HppInput, HppResult};

#[tauri::command]
fn calculate_hpp(input: HppInput) -> Result<HppResult, String> {
    HppCalculator::default()
        .calculate(&input)
        .map_err(|e| e.to_string())
}

fn store_path(app: &AppHandle) -> Result<PathBuf, String> {
    let dir = app
        .path()
        .app_data_dir()
        .map_err(|e| format!("Folder data aplikasi tidak ditemukan: {e}"))?;
    fs::create_dir_all(&dir).map_err(|e| format!("Gagal membuat folder data: {e}"))?;
    Ok(dir.join("products.json"))
}

#[tauri::command]
fn read_store(app: AppHandle) -> Result<String, String> {
    let path = store_path(&app)?;
    if !path.exists() {
        return Ok("[]".to_string());
    }
    fs::read_to_string(&path).map_err(|e| format!("Gagal membaca data: {e}"))
}

#[tauri::command]
fn write_store(app: AppHandle, contents: String) -> Result<(), String> {
    serde_json::from_str::<serde_json::Value>(&contents)
        .map_err(|_| "Data produk bukan JSON yang valid.".to_string())?;
    let path = store_path(&app)?;
    fs::write(&path, contents).map_err(|e| format!("Gagal menyimpan data: {e}"))
}

#[tauri::command]
fn export_backup(app: AppHandle, contents: String) -> Result<String, String> {
    let value: serde_json::Value = serde_json::from_str(&contents)
        .map_err(|_| "Data backup bukan JSON yang valid.".to_string())?;
    let pretty = serde_json::to_string_pretty(&value)
        .map_err(|e| format!("Gagal memformat backup: {e}"))?;
    let documents = app
        .path()
        .document_dir()
        .map_err(|e| format!("Folder Dokumen tidak ditemukan: {e}"))?;
    let dir = documents.join("Valua");
    fs::create_dir_all(&dir).map_err(|e| format!("Gagal membuat folder backup: {e}"))?;
    let stamp = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_err(|_| "Waktu sistem tidak valid.".to_string())?
        .as_secs();
    let path = dir.join(format!("valua-backup-{stamp}.json"));
    fs::write(&path, pretty).map_err(|e| format!("Gagal menulis backup: {e}"))?;
    Ok(path.to_string_lossy().to_string())
}

#[tauri::command]
fn open_path(path: String) -> Result<(), String> {
    Command::new("explorer")
        .arg("/select,")
        .arg(&path)
        .spawn()
        .map(|_| ())
        .map_err(|e| format!("Gagal membuka folder: {e}"))
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![
            calculate_hpp,
            read_store,
            write_store,
            export_backup,
            open_path
        ])
        .run(tauri::generate_context!())
        .expect("gagal menjalankan Valua");
}
