use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::time::{SystemTime, UNIX_EPOCH};

use tauri::{AppHandle, Manager};
use valua_hpp_core::{HppCalculator, HppInput, HppResult, MarketPriceResult};

const MAX_STORE_BYTES: usize = 2 * 1024 * 1024;
const MAX_PRODUCTS: usize = 500;
const MAX_MATERIALS: usize = 500;

#[tauri::command]
fn calculate_hpp(input: HppInput) -> Result<HppResult, String> {
    HppCalculator::default()
        .calculate(&input)
        .map_err(|e| e.to_string())
}

#[tauri::command]
fn evaluate_market_price(input: HppInput, selling_price: f64) -> Result<MarketPriceResult, String> {
    HppCalculator::default()
        .evaluate_market_price(&input, selling_price)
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

fn validate_store_payload(contents: &str) -> Result<(), String> {
    if contents.len() > MAX_STORE_BYTES {
        return Err("Ukuran data produk melebihi batas 2 MB.".to_string());
    }
    let value: serde_json::Value = serde_json::from_str(contents)
        .map_err(|_| "Data produk bukan JSON yang valid.".to_string())?;
    let arr = value
        .as_array()
        .ok_or_else(|| "Data produk harus berupa daftar JSON.".to_string())?;
    if arr.len() > MAX_PRODUCTS {
        return Err(format!("Jumlah produk melebihi batas {MAX_PRODUCTS} item."));
    }
    Ok(())
}

fn materials_path(app: &AppHandle) -> Result<PathBuf, String> {
    let dir = app
        .path()
        .app_data_dir()
        .map_err(|e| format!("Folder data aplikasi tidak ditemukan: {e}"))?;
    fs::create_dir_all(&dir).map_err(|e| format!("Gagal membuat folder data: {e}"))?;
    Ok(dir.join("materials.json"))
}

fn validate_materials_payload(contents: &str) -> Result<(), String> {
    if contents.len() > MAX_STORE_BYTES {
        return Err("Ukuran data master bahan melebihi batas 2 MB.".to_string());
    }
    let value: serde_json::Value = serde_json::from_str(contents)
        .map_err(|_| "Data master bahan bukan JSON yang valid.".to_string())?;
    let arr = value
        .as_array()
        .ok_or_else(|| "Data master bahan harus berupa daftar JSON.".to_string())?;
    if arr.len() > MAX_MATERIALS {
        return Err(format!("Jumlah master bahan melebihi batas {MAX_MATERIALS} item."));
    }
    Ok(())
}

fn validate_backup_payload(contents: &str) -> Result<String, String> {
    if contents.len() > MAX_STORE_BYTES {
        return Err("Ukuran data backup melebihi batas 2 MB.".to_string());
    }
    let value: serde_json::Value = serde_json::from_str(contents)
        .map_err(|_| "Data backup bukan JSON yang valid.".to_string())?;
    let products = value
        .get("products")
        .and_then(serde_json::Value::as_array)
        .ok_or_else(|| "Format backup tidak memiliki daftar produk yang valid.".to_string())?;
    if products.len() > MAX_PRODUCTS {
        return Err(format!("Jumlah produk backup melebihi batas {MAX_PRODUCTS} item."));
    }
    if let Some(materials) = value.get("materials") {
        let mat_arr = materials
            .as_array()
            .ok_or_else(|| "Format daftar master bahan pada backup tidak valid.".to_string())?;
        if mat_arr.len() > MAX_MATERIALS {
            return Err(format!(
                "Jumlah master bahan backup melebihi batas {MAX_MATERIALS} item."
            ));
        }
    }
    serde_json::to_string_pretty(&value).map_err(|e| format!("Gagal memformat backup: {e}"))
}

fn validate_backup_target(backup_dir: &Path, requested_path: &str) -> Result<PathBuf, String> {
    let canonical_root = backup_dir
        .canonicalize()
        .map_err(|_| "Folder backup belum tersedia.".to_string())?;
    let canonical_target = PathBuf::from(requested_path)
        .canonicalize()
        .map_err(|_| "File backup tidak ditemukan.".to_string())?;
    if canonical_target.parent() != Some(canonical_root.as_path()) || !canonical_target.is_file() {
        return Err("Lokasi file di luar folder backup resmi ditolak.".to_string());
    }
    let name = canonical_target
        .file_name()
        .and_then(|n| n.to_str())
        .unwrap_or("");
    if !name.starts_with("valua-backup-") || !name.ends_with(".json") {
        return Err("Hanya file backup Valua (.json) yang diizinkan.".to_string());
    }
    Ok(canonical_target)
}

#[tauri::command]
fn read_store(app: AppHandle) -> Result<String, String> {
    let path = store_path(&app)?;
    if !path.exists() {
        return Ok("[]".to_string());
    }
    let meta = fs::metadata(&path).map_err(|e| format!("Gagal memeriksa data: {e}"))?;
    if meta.len() > MAX_STORE_BYTES as u64 {
        return Err("Ukuran data lokal melebihi batas aman 2 MB.".to_string());
    }
    fs::read_to_string(&path).map_err(|e| format!("Gagal membaca data: {e}"))
}

#[tauri::command]
fn write_store(app: AppHandle, contents: String) -> Result<(), String> {
    validate_store_payload(&contents)?;
    let path = store_path(&app)?;
    let tmp_path = path.with_extension("json.tmp");
    fs::write(&tmp_path, &contents).map_err(|e| format!("Gagal menyiapkan penyimpanan data: {e}"))?;
    fs::rename(&tmp_path, &path).map_err(|e| {
        let _ = fs::remove_file(&tmp_path);
        format!("Gagal menyimpan data: {e}")
    })
}

#[tauri::command]
fn read_materials(app: AppHandle) -> Result<String, String> {
    let path = materials_path(&app)?;
    if !path.exists() {
        return Ok("[]".to_string());
    }
    let meta = fs::metadata(&path).map_err(|e| format!("Gagal memeriksa master bahan: {e}"))?;
    if meta.len() > MAX_STORE_BYTES as u64 {
        return Err("Ukuran data master bahan melebihi batas aman 2 MB.".to_string());
    }
    fs::read_to_string(&path).map_err(|e| format!("Gagal membaca master bahan: {e}"))
}

#[tauri::command]
fn write_materials(app: AppHandle, contents: String) -> Result<(), String> {
    validate_materials_payload(&contents)?;
    let path = materials_path(&app)?;
    let tmp_path = path.with_extension("json.tmp");
    fs::write(&tmp_path, &contents)
        .map_err(|e| format!("Gagal menyiapkan penyimpanan master bahan: {e}"))?;
    fs::rename(&tmp_path, &path).map_err(|e| {
        let _ = fs::remove_file(&tmp_path);
        format!("Gagal menyimpan master bahan: {e}")
    })
}

#[tauri::command]
fn export_backup(app: AppHandle, contents: String) -> Result<String, String> {
    let pretty = validate_backup_payload(&contents)?;
    let documents = app
        .path()
        .document_dir()
        .map_err(|e| format!("Folder Dokumen tidak ditemukan: {e}"))?;
    let dir = documents.join("Valua");
    fs::create_dir_all(&dir).map_err(|e| format!("Gagal membuat folder backup: {e}"))?;
    let stamp = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_err(|_| "Waktu sistem tidak valid.".to_string())?
        .as_millis();
    let path = dir.join(format!("valua-backup-{stamp}.json"));
    fs::write(&path, pretty).map_err(|e| format!("Gagal menulis backup: {e}"))?;
    Ok(path.to_string_lossy().to_string())
}

#[tauri::command]
fn open_path(app: AppHandle, path: String) -> Result<(), String> {
    let documents = app
        .path()
        .document_dir()
        .map_err(|e| format!("Folder Dokumen tidak ditemukan: {e}"))?;
    let backup_dir = documents.join("Valua");
    let safe_target = validate_backup_target(&backup_dir, &path)?;
    Command::new("explorer")
        .arg(format!("/select,{}", safe_target.display()))
        .spawn()
        .map(|_| ())
        .map_err(|e| format!("Gagal membuka folder: {e}"))
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![
            calculate_hpp,
            evaluate_market_price,
            read_store,
            write_store,
            read_materials,
            write_materials,
            export_backup,
            open_path
        ])
        .run(tauri::generate_context!())
        .expect("gagal menjalankan Valua");
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn menolak_payload_store_terlalu_besar_atau_terlalu_banyak_produk() {
        let oversized = format!("[\"{}\"]", "a".repeat(MAX_STORE_BYTES));
        assert!(validate_store_payload(&oversized).is_err());

        let items = vec!["{}"; MAX_PRODUCTS + 1].join(",");
        let too_many = format!("[{items}]");
        assert!(validate_store_payload(&too_many).is_err());
        assert!(validate_store_payload("[{}]").is_ok());

        let too_many_mat = format!("[{}]", vec!["{}"; MAX_MATERIALS + 1].join(","));
        assert!(validate_materials_payload(&too_many_mat).is_err());
        assert!(validate_materials_payload("[{}]").is_ok());
    }

    #[test]
    fn menolak_path_traversal_pada_open_path() {
        let temp = std::env::temp_dir().join("valua_security_test_dir");
        let _ = fs::remove_dir_all(&temp);
        fs::create_dir_all(&temp).unwrap();

        let valid_file = temp.join("valua-backup-123.json");
        fs::write(&valid_file, "{}").unwrap();
        assert!(validate_backup_target(&temp, valid_file.to_str().unwrap()).is_ok());

        let outside = std::env::temp_dir().join("valua-backup-outside.json");
        fs::write(&outside, "{}").unwrap();
        assert!(validate_backup_target(&temp, outside.to_str().unwrap()).is_err());

        let wrong_name = temp.join("cmd.exe");
        fs::write(&wrong_name, "x").unwrap();
        assert!(validate_backup_target(&temp, wrong_name.to_str().unwrap()).is_err());

        let _ = fs::remove_file(&outside);
        let _ = fs::remove_dir_all(&temp);
    }
}
