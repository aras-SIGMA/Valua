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
