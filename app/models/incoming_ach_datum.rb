# == Schema Information
#
# Table name: incoming_ach_data
#
#  id                      :bigint           not null, primary key
#  account_type            :string
#  amount_in_cents         :integer          not null
#  company_desc            :string
#  company_name            :string
#  confidence_scores       :jsonb            not null
#  description             :string
#  direction               :string
#  effective_date          :date
#  enriched_at             :datetime
#  external_created_at     :datetime
#  external_updated_at     :datetime
#  nacha_body              :jsonb            not null
#  name                    :string
#  paycheck_detected       :boolean          default(FALSE), not null
#  related_transaction_ids :text             not null, is an Array
#  risk_score              :string
#  sec_code                :string
#  status                  :string
#  trace_number            :string
#  transaction_code        :string
#  vendor_name             :string
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :integer          not null
#  bank_external_id        :string
#  company_external_id     :string
#  external_id             :string
#  org_id                  :string
#  original_transaction_id :string
#  paycheck_stream_id      :bigint
#  vendor_id               :integer
#  vendor_matcher_id       :integer
#
# Indexes
#
#  index_incoming_ach_data_on_account_id_and_effective_date  (account_id,effective_date)
#  index_incoming_ach_data_on_external_id                    (external_id) UNIQUE
#  index_incoming_ach_data_on_name_company_id_account_id     (name,company_external_id,account_id)
#  index_incoming_ach_data_on_original_transaction_id        (original_transaction_id)
#  index_incoming_ach_data_on_paycheck_stream_id             (paycheck_stream_id)
#  index_incoming_ach_data_on_status                         (status)
#
class IncomingAchDatum < ApplicationRecord
  belongs_to :account
  belongs_to :paycheck_stream, optional: true
  has_one :tran

  RISK_DANGER_KEY = 'danger'.freeze
  RISK_VERIFIED_KEY = 'verified'.freeze
  RISK_WARNING_KEY = 'warning'.freeze

  INCOMING_DIRECTION = 'credit'.freeze
  OUTGOING_DIRECTION = 'debit'.freeze

  PENDING_STATUS = 'pending'.freeze
  DONE_STATUS = 'done'.freeze
  FAILED_STATUS = 'failed'.freeze
  RETURNED_STATUS = 'returned'.freeze

  scope :failed, -> { where(status: [FAILED_STATUS, RETURNED_STATUS]) }
  scope :not_failed, -> { where.not(status: [FAILED_STATUS, RETURNED_STATUS]) }
  scope :credit, -> { where(direction: INCOMING_DIRECTION) }
  scope :pending, -> { where(status: PENDING_STATUS) }

  class << self
    include ApplicationHelper

    def to_enrichment_data(d)
      if d.is_a?(IncomingAchDatum)
        OpenStruct.new(
          id: d.id,
          original_name: "#{d.company_name} #{d.company_desc} #{d.sec_code}",
          amount_in_cents: d.amount_in_cents
        )
      else
        dd = OpenStruct.new(d)
        OpenStruct.new(
          id: dd.id,
          original_name: "#{dd.company_name} #{dd.company_desc} #{dd.sec_code}",
          amount_in_cents: dollars_to_cents_int(dd.amount)
        )
      end
    end
  end

  def credit?
    direction == INCOMING_DIRECTION
  end

  def debit?
    direction == OUTGOING_DIRECTION
  end

  def self_and_similar_records
    IncomingAchDatum
      .where(
        name:,
        company_external_id:,
        account_id:,
        company_name:
      )
  end

  def similar_records
    self_and_similar_records.where.not(id:)
  end

  def update_from_upstream(enrichment: nil)
    IncomingAches::Upserter.new(
      account:,
      enrichment:,
      data: upstream_data
    ).process
  end

  def upstream_data
    return unless external_id

    if HiddenTemple::Client.online?
      HiddenTemple::IncomingAch.new.get(id: external_id)
    else
      account.vault_client.incoming_ach_api.get(
        id: external_id
      )&.data
    end
  end
end
