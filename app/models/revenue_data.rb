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
#  paid_ad_spend_in_cents            :integer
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
class RevenueData < ApplicationRecord
  validates_presence_of :reporting_month
  validates_uniqueness_of :reporting_month
  before_validation :truncate_to_month

  private

  def truncate_to_month
    self.reporting_month = reporting_month&.beginning_of_month
  end
end
