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

impl HppCalculator {
    pub fn convert(&self, quantity: f64, from: &str, to: &str) -> Result<f64, HppError> {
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
        if input.output_quantity <= 0.0 {
            return Err(HppError("Jumlah output per batch harus lebih dari 0."));
        }
        if input.rounding_step <= 0 || input.rounding_step % 500 != 0 {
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
        for channel in &input.channels {
            if !(0.0..1.0).contains(&channel.commission_rate) {
                return Err(HppError(
                    "Komisi harus antara 0 dan kurang dari 100%.",
                ));
            }
        }

        let mut bahan = 0_i64;
        let mut kemasan = 0_i64;
        let mut overhead = 0_i64;
        for line in &input.cost_lines {
            let converted = self.convert(line.quantity, &line.unit, &line.price_unit)?;
            let cost = (converted * line.unit_price).round() as i64;
            match line.group {
                CostGroup::Bahan => bahan += cost,
                CostGroup::Kemasan => kemasan += cost,
                CostGroup::Overhead => overhead += cost,
            }
        }

        let batch = bahan + kemasan + overhead;
        let hpp_per_unit = batch as f64 / input.output_quantity;
        let warning_floor = hpp_per_unit * (1.0 + self.warning_margin_rate);
        let ppn_multiplier = if input.ppn_on_commission {
            1.0 + self.ppn_rate
        } else {
            1.0
        };
        let step = input.rounding_step as f64;

        let channels = input
            .channels
            .iter()
            .map(|channel| {
                let raw_price = (input.target_net + channel.fixed_fee * ppn_multiplier)
                    / (1.0 - channel.commission_rate * ppn_multiplier);
                let price = (raw_price / step).ceil() * step;
                let commission = price * channel.commission_rate;
                let ppn = if input.ppn_on_commission {
                    (commission + channel.fixed_fee) * self.ppn_rate
                } else {
                    0.0
                };
                let net_received = price - commission - channel.fixed_fee - ppn;
                ChannelResult {
                    id: channel.id.clone(),
                    raw_price,
                    price: price as i64,
                    net_received,
                    warning: net_received < warning_floor,
                }
            })
            .collect();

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
}
