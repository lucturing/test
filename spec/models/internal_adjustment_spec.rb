# == Schema Information
#
# Table name: internal_adjustments
#
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  canceled_at              :datetime
#  code                     :string           not null
#  creator_type             :string           not null
#  error_message            :string
#  from_type                :string           not null
#  idempotency_key          :string           not null
#  processing_completed_at  :datetime
#  processing_initiated_at  :datetime
#  realized_amount_in_cents :integer          default(0), not null
#  reason                   :text
#  source_type              :string
#  status                   :string
#  subcode                  :string
#  to_type                  :string           not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  creator_id               :integer          not null
#  from_id                  :integer          not null
#  source_id                :integer
#  to_id                    :integer          not null
#
# Indexes
#
#  index_internal_adjustments_on_code                         (code)
#  index_internal_adjustments_on_creator_type_and_creator_id  (creator_type,creator_id)
#  index_internal_adjustments_on_from_type_and_from_id        (from_type,from_id)
#  index_internal_adjustments_on_idempotency_key              (idempotency_key) UNIQUE
#  index_internal_adjustments_on_source_type_and_source_id    (source_type,source_id)
#  index_internal_adjustments_on_status                       (status)
#  index_internal_adjustments_on_to_type_and_to_id            (to_type,to_id)
#
require 'rails_helper'

RSpec.describe InternalAdjustment, type: :model do
  let(:ia) do
    build(
      :internal_adjustment,
      from: create(:internal_account),
      to: create(:account),
      amount_in_cents: 3000,
      code: Fee::WIRE_KEY
    )
  end

  describe '::LIST' do
    it 'contains the expected values' do
      expect(InternalAdjustment::LIST).to match_array %w[
                    wire_fee
                    wire_return
                    other
                    account_close_charge_off
                    interest_disbursement
                    referral_conversion_referrer
                    referral_conversion_referred
                    marketing_promo
                    out_of_network_atm_fee
                    out_of_network_atm_fee_return
                    premium_taxes_fee
                    foreign_transaction_fee_percent
                    foreign_transaction_fee_percent_return
                    foreign_out_of_network_atm_fee
                    foreign_out_of_network_atm_fee_return
                    premium_fee
                    premium_fee_return
                    check_issue_fee
                    check_issue_fee_return
                    card_replacement_fee
                    card_replacement_fee_return
                    astra_ach_credit_fee_percent
                    astra_ach_credit_fee_percent_return
                  ]
    end
  end

  describe 'ensure_reason' do
    it 'stores the code as the reason when not specified' do
      expect(ia.reason).to eq nil
      ia.save
      expect(ia.reason).to eq ia.code
    end

    it 'doesnt overwrite the existing reason' do
      ia.reason = 'my reason'
      ia.save
      expect(ia.reload.reason).to eq 'my reason'
    end
  end

  describe '#process' do
    it 'doesnt do anything if its already in processing' do
      expect(ia).to receive(:in_processing?).and_return true
      expect(InternalAdjustments::Processor).to_not receive(:new)
      ia.process
    end

    it 'doesnt do anything if its already completed processing' do
      expect(ia).to receive(:completed_processing?).and_return true
      expect(InternalAdjustments::Processor).to_not receive(:new)
      ia.process
    end

    it 'calls to the processor to do its thang' do
      iap = InternalAdjustments::Processor.new(ia: ia)
      expect(iap).to receive(:process)
      expect(InternalAdjustments::Processor).to receive(:new).with(
        ia: ia
      ).and_return iap
      ia.process
    end
  end

  describe '#in_processing?' do
    it 'returns false if its not currently in processing' do
      expect(ia.in_processing?).to eq false
    end

    it 'returns true if its in processing' do
      ia.update(processing_initiated_at: Time.current)
      expect(ia.in_processing?).to eq true
    end

    it 'returns false if it has completed processing' do
      ia.update(
        processing_initiated_at: Time.current,
        processing_completed_at: Time.current
      )
      expect(ia.in_processing?).to eq false
    end
  end

  describe '#completed_processing?' do
    it 'returns false if its not completed' do
      expect(ia.in_processing?).to eq false
    end

    it 'returns true if it is completed' do
      ia.update(processing_completed_at: Time.current)
      expect(ia.in_processing?).to eq false
    end
  end
end
