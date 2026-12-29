use serde::{Deserialize, Serialize};
use std::error::Error;
use std::fmt;

#[derive(Debug, Clone)]
pub struct HppError(pub &'static str);

impl fmt::Display for HppError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(self.0)
    }
}

impl Error for HppError {}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum CostGroup {
    Bahan,
    Kemasan,
    Overhead,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CostLine {
    pub group: CostGroup,
    pub name: String,
    pub quantity: f64,
    pub unit: String,
    pub unit_price: f64,
    pub price_unit: String,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ChannelInput {
    pub id: String,
    pub commission_rate: f64,
    pub fixed_fee: f64,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct HppInput {
    pub cost_lines: Vec<CostLine>,
    pub output_quantity: f64,
    pub rounding_step: i64,
    pub target_net: f64,
    pub ppn_on_commission: bool,
    pub channels: Vec<ChannelInput>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct HppTotals {
    pub bahan: i64,
    pub kemasan: i64,
    pub overhead: i64,
    pub batch: i64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ChannelResult {
    pub id: String,
    pub raw_price: f64,
    pub price: i64,
    pub net_received: f64,
    pub warning: bool,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct HppResult {
    pub totals: HppTotals,
    pub hpp_per_unit: f64,
    pub channels: Vec<ChannelResult>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct MarketChannelResult {
    pub id: String,
    pub selling_price: f64,
    pub net_received: f64,
    pub profit: f64,
    pub margin_percent: f64,
    pub warning: bool,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct MarketPriceResult {
    pub totals: HppTotals,
    pub hpp_per_unit: f64,
    pub selling_price: f64,
    pub channels: Vec<MarketChannelResult>,
}

pub struct HppCalculator {
    pub ppn_rate: f64,
    pub warning_margin_rate: f64,
}

impl Default for HppCalculator {
    fn default() -> Self {
        Self {
            ppn_rate: 0.11,
            warning_margin_rate: 0.15,
        }
    }
}

fn unit_factor(unit: &str) -> Option<(f64, &'static str)> {
    match unit {
        "g" => Some((1.0, "mass")),
        "ons" => Some((100.0, "mass")),
        "kg" => Some((1000.0, "mass")),
        "ml" => Some((1.0, "volume")),
        "L" => Some((1000.0, "volume")),
        "cm" => Some((1.0, "length")),
        "m" => Some((100.0, "length")),
        "pcs" | "unit" | "porsi" | "lembar" | "kaleng" | "batch" => Some((1.0, "count")),
        "lusin" => Some((12.0, "count")),
        "kodi" => Some((20.0, "count")),
        "gross" => Some((144.0, "count")),
        _ => None,
    }
}

const MAX_COST_LINES: usize = 500;
const MAX_CHANNELS: usize = 50;
const MAX_AMOUNT: f64 = 1_000_000_000_000_000.0;
const MAX_AMOUNT_I64: i64 = 1_000_000_000_000_000;

impl HppCalculator {
    pub fn convert(&self, quantity: f64, from: &str, to: &str) -> Result<f64, HppError> {
        if !quantity.is_finite() {
            return Err(HppError("Angka melebihi batas maksimum perhitungan."));
        }
        let (from_factor, from_dim) =
            unit_factor(from).ok_or(HppError("Satuan tidak sejenis atau tidak dikenal."))?;
        let (to_factor, to_dim) =
            unit_factor(to).ok_or(HppError("Satuan tidak sejenis atau tidak dikenal."))?;
        if from_dim != to_dim {
            return Err(HppError("Satuan tidak sejenis atau tidak dikenal."));
        }
        Ok(quantity * from_factor / to_factor)
    }

    pub fn calculate(&self, input: &HppInput) -> Result<HppResult, HppError> {
        if input.cost_lines.len() > MAX_COST_LINES || input.channels.len() > MAX_CHANNELS {
            return Err(HppError(
                "Jumlah baris biaya atau kanal melebihi batas maksimum.",
            ));
        }
        if !self.ppn_rate.is_finite()
            || self.ppn_rate < 0.0
            || !self.warning_margin_rate.is_finite()
            || self.warning_margin_rate < 0.0
        {
            return Err(HppError("Angka melebihi batas maksimum perhitungan."));
        }
        if !input.output_quantity.is_finite() {
            if input.output_quantity.is_nan() || input.output_quantity.is_sign_negative() {
                return Err(HppError("Jumlah output per batch harus lebih dari 0."));
            }
            return Err(HppError("Angka melebihi batas maksimum perhitungan."));
        }
        if input.output_quantity <= 0.0 {
            return Err(HppError("Jumlah output per batch harus lebih dari 0."));
        }
        if input.output_quantity > MAX_AMOUNT {
            return Err(HppError("Angka melebihi batas maksimum perhitungan."));
        }
        if input.rounding_step <= 0
            || input.rounding_step > 1_000_000_000
            || input.rounding_step % 500 != 0
        {
            return Err(HppError("Pembulatan harus kelipatan Rp500."));
        }
        if input.target_net < 0.0
            || input
                .cost_lines
                .iter()
                .any(|c| c.quantity < 0.0 || c.unit_price < 0.0)
            || input.channels.iter().any(|c| c.fixed_fee < 0.0)
        {
            return Err(HppError(
                "Kuantitas, harga satuan, target, dan biaya tetap tidak boleh negatif.",
            ));
        }
        if !input.target_net.is_finite()
            || input.target_net > MAX_AMOUNT
            || input.cost_lines.iter().any(|c| {
                !c.quantity.is_finite()
                    || !c.unit_price.is_finite()
                    || c.quantity > MAX_AMOUNT
                    || c.unit_price > MAX_AMOUNT
            })
            || input
                .channels
                .iter()
                .any(|c| !c.fixed_fee.is_finite() || c.fixed_fee > MAX_AMOUNT)
        {
            return Err(HppError("Angka melebihi batas maksimum perhitungan."));
        }

        let ppn_multiplier = if input.ppn_on_commission {
            1.0 + self.ppn_rate
        } else {
            1.0
        };

        for channel in &input.channels {
            if !channel.commission_rate.is_finite() || !(0.0..1.0).contains(&channel.commission_rate)
            {
                return Err(HppError(
                    "Komisi harus antara 0 dan kurang dari 100%.",
                ));
            }
            if 1.0 - channel.commission_rate * ppn_multiplier <= 1e-12 {
                return Err(HppError(
                    "Total komisi dan PPN tidak boleh 100% atau lebih.",
                ));
            }
        }

        let mut bahan = 0_i64;
        let mut kemasan = 0_i64;
        let mut overhead = 0_i64;
        for line in &input.cost_lines {
            let converted = self.convert(line.quantity, &line.unit, &line.price_unit)?;
            let raw_cost = converted * line.unit_price;
            if !raw_cost.is_finite() || raw_cost > MAX_AMOUNT {
                return Err(HppError("Angka melebihi batas maksimum perhitungan."));
            }
            let cost = raw_cost.round() as i64;
            let acc = match line.group {
                CostGroup::Bahan => &mut bahan,
                CostGroup::Kemasan => &mut kemasan,
                CostGroup::Overhead => &mut overhead,
            };
            *acc = acc
                .checked_add(cost)
                .filter(|&v| v <= MAX_AMOUNT_I64)
                .ok_or(HppError("Angka melebihi batas maksimum perhitungan."))?;
        }

        let batch = bahan
            .checked_add(kemasan)
            .and_then(|v| v.checked_add(overhead))
            .filter(|&v| v <= MAX_AMOUNT_I64)
            .ok_or(HppError("Angka melebihi batas maksimum perhitungan."))?;
        let hpp_per_unit = batch as f64 / input.output_quantity;
        let warning_floor = hpp_per_unit * (1.0 + self.warning_margin_rate);
        let step = input.rounding_step as f64;

        let mut channels = Vec::with_capacity(input.channels.len());
        for channel in &input.channels {
            let denom = 1.0 - channel.commission_rate * ppn_multiplier;
            let raw_price = (input.target_net + channel.fixed_fee * ppn_multiplier) / denom;
            let price = (raw_price / step).ceil() * step;
            if !raw_price.is_finite() || !price.is_finite() || price > MAX_AMOUNT {
                return Err(HppError("Angka melebihi batas maksimum perhitungan."));
            }
            let commission = price * channel.commission_rate;
            let ppn = if input.ppn_on_commission {
                (commission + channel.fixed_fee) * self.ppn_rate
            } else {
                0.0
            };
            let net_received = price - commission - channel.fixed_fee - ppn;
            channels.push(ChannelResult {
                id: channel.id.clone(),
                raw_price,
                price: price as i64,
                net_received,
                warning: net_received < warning_floor,
            });
        }

        Ok(HppResult {
            totals: HppTotals {
                bahan,
                kemasan,
                overhead,
                batch,
            },
            hpp_per_unit,
            channels,
        })
    }

    pub fn evaluate_market_price(
        &self,
        input: &HppInput,
        selling_price: f64,
    ) -> Result<MarketPriceResult, HppError> {
        if !selling_price.is_finite() {
            if selling_price.is_nan() || selling_price.is_sign_negative() {
                return Err(HppError("Harga jual pasar harus lebih dari 0."));
            }
            return Err(HppError("Angka melebihi batas maksimum perhitungan."));
        }
        if selling_price <= 0.0 {
            return Err(HppError("Harga jual pasar harus lebih dari 0."));
        }
        if selling_price > MAX_AMOUNT {
            return Err(HppError("Angka melebihi batas maksimum perhitungan."));
        }

        let base = self.calculate(input)?;
        let warning_floor = base.hpp_per_unit * (1.0 + self.warning_margin_rate);
        let mut channels = Vec::with_capacity(input.channels.len());
        for channel in &input.channels {
            let commission = selling_price * channel.commission_rate;
            let ppn = if input.ppn_on_commission {
                (commission + channel.fixed_fee) * self.ppn_rate
            } else {
                0.0
            };
            let net_received = selling_price - commission - channel.fixed_fee - ppn;
            let profit = net_received - base.hpp_per_unit;
            let margin_percent = (profit / selling_price) * 100.0;
            channels.push(MarketChannelResult {
                id: channel.id.clone(),
                selling_price,
                net_received,
                profit,
                margin_percent,
                warning: net_received < warning_floor,
            });
        }

        Ok(MarketPriceResult {
            totals: base.totals,
            hpp_per_unit: base.hpp_per_unit,
            selling_price,
            channels,
        })
    }
}
