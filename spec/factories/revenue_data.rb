# == Schema Information
#
# Table name: revenue_data
#
#  id                                :bigint           not null, primary key
#  gross_interchange_in_cents        :integer
#  interest_in_cents                 :integer
#  net_interchange_in_cents          :integer
#  offers_affiliate_revenue_in_cents :integer
#  offers_conversion_count           :integer
#  offers_payout_price_in_cents      :integer
#  processing_volume_in_cents        :integer
#  reporting_month                   :date             not null
#  zeta_interchange_in_cents         :integer
#  created_at                        :datetime         not null
#  updated_at                        :datetime         not null
#
# Indexes
#
#  index_revenue_data_on_reporting_month  (reporting_month)
#
FactoryBot.define do
  factory :revenue_data do
    processing_volume_in_cents { 1 }
    gross_interchange_in_cents { 1 }
    net_interchange_in_cents { 1 }
    zeta_interchange_in_cents { 1 }
    interest_in_cents { 1 }
    offers_affiliate_revenue_in_cents { 1 }
    offers_conversion_count { 1 }
    offers_payout_price_in_cents { 1 }
  end
end
