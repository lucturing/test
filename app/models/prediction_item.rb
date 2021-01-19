# == Schema Information
#
# Table name: prediction_items
#
#  id               :bigint           not null, primary key
#  amount_in_cents  :integer          not null
#  amount_type      :string           not null
#  code             :string           not null
#  confidence_score :integer
#  meta             :jsonb            not null
#  resolution       :string
#  resolved_at      :datetime
#  resolver_type    :string
#  source_type      :string
#  status           :string           default("inactive"), not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  account_id       :integer          not null
#  resolver_id      :integer
#  source_id        :integer
#
# Indexes
#
#  index_prediction_items_on_account_id                 (account_id)
#  index_prediction_items_on_resolved_at                (resolved_at)
#  index_prediction_items_on_source_type_and_source_id  (source_type,source_id) UNIQUE
#  index_prediction_items_on_status                     (status)
#
class PredictionItem < ApplicationRecord
  belongs_to :source, polymorphic: true, optional: true
  belongs_to :account
  belongs_to :resolver, polymorphic: true

  has_many :trans

  validates_presence_of :account_id

  before_create :derive_schedule
  after_create :run_predict

  scope :active, -> { where(resolved_at: nil) }

  def derive_schedule
    Predictive::TransDeriver.new(item: self).process if source_type == 'Tran'
  end

  def run_predict
    if source_type == 'CheckDeposit'
      Predictive::TransDeriver.new(item: self).process
    else
      async_predict
    end
  end

  def async_predict
    Predictive::TransDeriverJob.new(id: id).perform_later
  end

  def resolve(resolver: nil, resolution: '')
    trans.destroy_all
    update(
      resolved_at: Time.now.utc, resolver: resolver, resolution: resolution
    )
  end
end
