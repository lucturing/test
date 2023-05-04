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
#  source_type                        :string           not null
#  status                             :string
#  transaction_ids                    :text             default([]), not null, is an Array
#  created_at                         :datetime         not null
#  updated_at                         :datetime         not null
#  account_id                         :string
#  bill_id                            :integer
#  category_id                        :integer
#  source_id                          :integer          not null
#  stream_id                          :string           not null
#
# Indexes
#
#  index_recurring_item_streams_on_archived_at                (archived_at)
#  index_recurring_item_streams_on_flow                       (flow)
#  index_recurring_item_streams_on_promoted_at                (promoted_at)
#  index_recurring_item_streams_on_source_type_and_source_id  (source_type,source_id)
#  index_recurring_item_streams_on_stream_id                  (stream_id) UNIQUE
#
class RecurringItemStream < ApplicationRecord
  belongs_to :source, polymorphic: true
  belongs_to :bill, optional: true

  has_one :prediction_item, as: :source
  has_many :possible_trans, through: :prediction_item
  has_many :trans
  validates_presence_of :source_id, :source_type, :merchant_name, :description

  scope :not_archived, -> { where(archived_at: nil) }
  scope :not_promoted, -> { where(promoted_at: nil) }
  scope :active, -> { where(is_active: true) }
  scope :bills, -> { where(flow: 'bill') }
  scope :paychecks, -> { where(flow: 'paycheck') }

  after_create :run_predictions
  after_save :run_predictions, if: :saved_change_to_transaction_ids?

  def archive!
    update(archived_at: Time.current) unless archived_at
  end

  def promote!(bill:)
    update(promoted_at: Time.current, bill: bill) unless promoted_at
  end

  def next_predicted_date
    scheduler.projected_next_day
  end

  def scheduler
    @scheduler = Predictive::PaycheckCreator.new(stream: self).scheduler
  end

  def run_predictions
    return unless flow == RecurringItemStreams::Paychecks::FLOW
    Predictive::PaycheckCreator.new(stream: self).process
  end

  def trans
    @trans ||= Tran.where(id: transaction_ids)
  end
end
