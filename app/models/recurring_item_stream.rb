# == Schema Information
#
# Table name: recurring_item_streams
#
#  id                                 :bigint           not null, primary key
#  archived_at                        :datetime
#  average_amount_in_cents            :integer
#  category                           :text             default([]), not null, is an Array
#  description                        :string           not null
#  first_date                         :date
#  flow                               :string           default("bill"), not null
#  frequency                          :string
#  is_active                          :boolean          default(TRUE), not null
#  last_amount_in_cents               :integer
#  last_date                          :date
#  merchant_name                      :string           not null
#  personal_finance_detailed_category :string
#  personal_finance_primary_category  :string
#  promoted_at                        :datetime
#  result_type                        :string
#  source_type                        :string           not null
#  status                             :string
#  transaction_ids                    :text             default([]), not null, is an Array
#  created_at                         :datetime         not null
#  updated_at                         :datetime         not null
#  account_id                         :string
#  category_id                        :integer
#  result_id                          :integer
#  source_id                          :integer          not null
#  stream_id                          :string           not null
#
# Indexes
#
#  index_recurring_item_streams_on_archived_at                (archived_at)
#  index_recurring_item_streams_on_flow                       (flow)
#  index_recurring_item_streams_on_promoted_at                (promoted_at)
#  index_recurring_item_streams_on_result_id_and_result_type  (result_id,result_type)
#  index_recurring_item_streams_on_source_type_and_source_id  (source_type,source_id)
#  index_recurring_item_streams_on_stream_id                  (stream_id) UNIQUE
#
class RecurringItemStream < ApplicationRecord
  belongs_to :source, polymorphic: true
  belongs_to :result, polymorphic: true, optional: true

  has_one :prediction_item, as: :source
  has_many :possible_trans, through: :prediction_item
  has_many :trans
  has_many :automations
  validates_presence_of :source_id, :source_type, :merchant_name, :description

  scope :not_archived, -> { where(archived_at: nil) }
  scope :not_promoted, -> { where(promoted_at: nil) }
  scope :active, -> { where(is_active: true) }
  scope :bill_suggestions, -> { where(flow: 'bill') }
  scope :paycheck_suggestions, -> { where(flow: 'paycheck') }

  after_create :run_predictions

  def bill?
    flow == 'bill'
  end

  def paycheck?
    flow == 'paycheck'
  end

  def archive!
    update(archived_at: Time.current) unless archived_at
    prediction_item&.resolve
  end

  def unarchive!
    update(archived_at: nil)
  end

  def promote!(result:, promoter: nil)
    update(promoted_at: Time.current, result:).tap do |success|
      prediction_item&.resolve(resolver: promoter)
      possible_trans.not_expired.update_all(expired_at: Time.current) if success
    end
  end

  def unpromote!
    update(promoted_at: nil, result: nil)
    prediction_item&.unresolve!
  end

  def archived?
    archived_at.present?
  end

  def promoted?
    promoted_at.present?
  end

  def next_predicted_date
    return if trans.empty?

    scheduler&.schedule&.find { |date| date > Date.current }
  end

  def scheduler
    @scheduler = Predictive::PaycheckCreator.new(stream: self).scheduler
  end

  def run_predictions
    return unless flow == RecurringItemStreams::Paychecks::FLOW
    return if archived? || promoted?

    Predictive::PaycheckCreator.new(stream: self).process
  end
end
