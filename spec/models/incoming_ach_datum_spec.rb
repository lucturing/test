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
require 'rails_helper'

RSpec.describe IncomingAchDatum, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"

  describe '.to_enrichment_data' do
    context 'with a hash of data' do
      it 'returns expected data' do
        expect(described_class.to_enrichment_data(
                 {
                   id: 1,
                   amount: '1.00',
                   company_desc: 'company_desc',
                   company_name: 'company_name',
                   sec_code: 'sec_code'
                 }
               )).to have_attributes(
                 id: 1,
                 original_name: 'company_name company_desc sec_code',
                 amount_in_cents: 100
               )
      end
    end

    context 'with an incoming ACH datum' do
      it 'returns expected data' do
        incoming_ach_datum = described_class.new(
          id: 1,
          amount_in_cents: 100,
          company_desc: 'company_desc',
          company_name: 'company_name',
          sec_code: 'sec_code'
        )

        expect(described_class.to_enrichment_data(incoming_ach_datum)).to have_attributes(
          id: 1,
          original_name: 'company_name company_desc sec_code',
          amount_in_cents: 100
        )
      end
    end
  end
end
