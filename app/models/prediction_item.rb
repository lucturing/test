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
  belongs_to :resolver, polymorphic: true, optional: true

  has_many :possible_trans, dependent: :destroy
  has_many :prediction_feedbacks

  validates_presence_of :account_id

  after_create :run_predict

  scope :active, -> { where(resolved_at: nil) }

  def run_predict(now: true)
    unless source_type.in?(
      [CheckDeposit.name,
       Transfer.name,
       BillPayment.name,
       if PaycheckStream.paychecks_enabled?
         PaycheckStream.name
       else
         RecurringItemStream.name
       end]
    )
      return
    end

    now ? Predictive::TransDeriver.new(item: self).process : async_predict
  end

  def async_predict
    Predictive::TransDeriverJob.perform_later(id:)
  end

  def resolved?
    resolved_at.present?
  end

  def resolve(resolver: nil, resolution: '')
    possible_trans.where(expired_at: nil).update_all(expired_at: Time.current)
    update(
      resolved_at: Time.current,
      resolver:,
      resolution:
    )
  end

  def unresolve!
    update(resolved_at: nil, resolver: nil, resolution: nil)
    run_predict
  end
end
