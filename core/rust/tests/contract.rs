use serde_json::Value;
use valua_hpp_core::{HppCalculator, HppInput};

const CONTRACT_PATH: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../../contracts/hpp_cases.json");
const TOLERANCE: f64 = 1e-6;

fn load_contract() -> Value {
    let content = std::fs::read_to_string(CONTRACT_PATH).expect("contracts/hpp_cases.json tidak ditemukan");
    serde_json::from_str(&content).expect("JSON kontrak tidak valid")
}

fn num(value: &Value) -> f64 {
    value.as_f64().expect("angka expected")
}

#[test]
fn semua_kasus_kontrak_lulus() {
    let contract = load_contract();
    let calculator = HppCalculator {
        ppn_rate: num(&contract["ppnRate"]),
        warning_margin_rate: num(&contract["warningMarginRate"]),
    };

    for case in contract["cases"].as_array().expect("cases array") {
        let id = case["id"].as_str().unwrap();
        let input: HppInput = serde_json::from_value(case["input"].clone())
            .unwrap_or_else(|e| panic!("{id}: input tidak valid: {e}"));
        let expected = &case["expected"];
        let result = calculator
            .calculate(&input)
            .unwrap_or_else(|e| panic!("{id}: kalkulasi gagal: {e}"));

        assert_eq!(result.totals.bahan, num(&expected["totals"]["bahan"]) as i64, "{id}: bahan");
        assert_eq!(result.totals.kemasan, num(&expected["totals"]["kemasan"]) as i64, "{id}: kemasan");
        assert_eq!(result.totals.overhead, num(&expected["totals"]["overhead"]) as i64, "{id}: overhead");
        assert_eq!(result.totals.batch, num(&expected["totals"]["batch"]) as i64, "{id}: batch");
        assert!(
            (result.hpp_per_unit - num(&expected["hppPerUnit"])).abs() < TOLERANCE,
            "{id}: hppPerUnit"
        );

        let expected_channels = expected["channels"].as_array().unwrap();
        assert_eq!(result.channels.len(), expected_channels.len(), "{id}: jumlah kanal");
        for (got, want) in result.channels.iter().zip(expected_channels.iter()) {
            let ch = want["id"].as_str().unwrap();
            assert_eq!(got.id, ch, "{id}: id kanal");
            assert!((got.raw_price - num(&want["rawPrice"])).abs() < TOLERANCE, "{id}/{ch}: rawPrice");
            assert_eq!(got.price, num(&want["price"]) as i64, "{id}/{ch}: price");
            assert!((got.net_received - num(&want["netReceived"])).abs() < TOLERANCE, "{id}/{ch}: netReceived");
            assert_eq!(got.warning, want["warning"].as_bool().unwrap(), "{id}/{ch}: warning");
        }
    }
}

#[test]
fn output_json_memakai_nama_kontrak() {
    let contract = load_contract();
    let calculator = HppCalculator::default();
    let input: HppInput = serde_json::from_value(contract["cases"][0]["input"].clone()).unwrap();
    let result = calculator.calculate(&input).unwrap();
    let json = serde_json::to_value(&result).unwrap();
    assert!(json.get("hppPerUnit").is_some(), "hppPerUnit harus camelCase");
    assert!(json["totals"].get("batch").is_some(), "totals.batch harus ada");
    assert!(json["channels"][0].get("rawPrice").is_some(), "rawPrice harus camelCase");
    assert!(json["channels"][0].get("netReceived").is_some(), "netReceived harus camelCase");
}

#[test]
fn semua_kasus_validasi_lulus() {
    let contract = load_contract();
    let calculator = HppCalculator::default();

    for case in contract["validationCases"].as_array().expect("validationCases array") {
        let id = case["id"].as_str().unwrap();
        let input: HppInput = serde_json::from_value(case["input"].clone())
            .unwrap_or_else(|e| panic!("{id}: input tidak valid: {e}"));
        let err = calculator
            .calculate(&input)
            .expect_err(&format!("{id}: seharusnya gagal validasi"));
        assert_eq!(err.to_string(), case["expectedError"].as_str().unwrap(), "{id}");
    }
}

#[test]
fn menolak_nan_infinity_dan_batas_baris_tanpa_panic() {
    let contract = load_contract();
    let calculator = HppCalculator::default();
    let base: HppInput = serde_json::from_value(contract["cases"][0]["input"].clone()).unwrap();

    let mut nan_qty = base.clone();
    nan_qty.output_quantity = f64::NAN;
    assert!(calculator.calculate(&nan_qty).is_err());

    let mut inf_price = base.clone();
    inf_price.cost_lines[0].unit_price = f64::INFINITY;
    assert_eq!(
        calculator.calculate(&inf_price).unwrap_err().to_string(),
        "Angka melebihi batas maksimum perhitungan."
    );

    let mut div_zero = base.clone();
    div_zero.ppn_on_commission = true;
    div_zero.channels[0].commission_rate = 1.0 / 1.11;
    assert_eq!(
        calculator.calculate(&div_zero).unwrap_err().to_string(),
        "Total komisi dan PPN tidak boleh 100% atau lebih."
    );

    let mut too_many = base.clone();
    too_many.cost_lines = vec![base.cost_lines[0].clone(); 501];
    assert_eq!(
        calculator.calculate(&too_many).unwrap_err().to_string(),
        "Jumlah baris biaya atau kanal melebihi batas maksimum."
    );
}

#[test]
fn semua_kasus_cek_harga_pasar_lulus() {
    let contract = load_contract();
    let calculator = HppCalculator {
        ppn_rate: num(&contract["ppnRate"]),
        warning_margin_rate: num(&contract["warningMarginRate"]),
    };

    for case in contract["marketPriceCases"].as_array().expect("marketPriceCases array") {
        let id = case["id"].as_str().unwrap();
        let selling_price = num(&case["sellingPrice"]);
        let input: HppInput = serde_json::from_value(case["input"].clone())
            .unwrap_or_else(|e| panic!("{id}: input tidak valid: {e}"));
        let expected = &case["expected"];
        let result = calculator
            .evaluate_market_price(&input, selling_price)
            .unwrap_or_else(|e| panic!("{id}: evaluasi harga pasar gagal: {e}"));

        assert!((result.hpp_per_unit - num(&expected["hppPerUnit"])).abs() < TOLERANCE, "{id}: hppPerUnit");
        let expected_channels = expected["channels"].as_array().unwrap();
        assert_eq!(result.channels.len(), expected_channels.len(), "{id}: jumlah kanal");
        for (got, want) in result.channels.iter().zip(expected_channels.iter()) {
            let ch = want["id"].as_str().unwrap();
            assert_eq!(got.id, ch, "{id}: id kanal");
            assert!((got.net_received - num(&want["netReceived"])).abs() < TOLERANCE, "{id}/{ch}: netReceived");
            assert!((got.profit - num(&want["profit"])).abs() < TOLERANCE, "{id}/{ch}: profit");
            assert!((got.margin_percent - num(&want["marginPercent"])).abs() < TOLERANCE, "{id}/{ch}: marginPercent");
            assert_eq!(got.warning, want["warning"].as_bool().unwrap(), "{id}/{ch}: warning");
        }
    }

    let base: HppInput = serde_json::from_value(contract["cases"][0]["input"].clone()).unwrap();
    assert_eq!(
        calculator.evaluate_market_price(&base, 0.0).unwrap_err().to_string(),
        "Harga jual pasar harus lebih dari 0."
    );
    assert_eq!(
        calculator.evaluate_market_price(&base, f64::INFINITY).unwrap_err().to_string(),
        "Angka melebihi batas maksimum perhitungan."
    );
}
