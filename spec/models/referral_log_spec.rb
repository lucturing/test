# == Schema Information
#
# Table name: referral_logs
#
#  id                              :bigint           not null, primary key
#  actual_referrer_payout_in_cents :integer
#  converted_at                    :datetime
#  converted_full_at               :datetime
#  expired_at                      :datetime
#  expired_reason                  :string
#  flag_level                      :string
#  flagged_at                      :datetime
#  invalidated_at                  :datetime
#  invalidated_reason              :string
#  ip_address                      :string
#  os                              :string
#  previously_flagged_at           :datetime
#  process_on                      :date
#  processed_at                    :datetime
#  referred_payout_code            :string
#  referred_payout_in_cents        :integer
#  referrer_payout_cap_utilization :integer
#  referrer_payout_code            :string
#  referrer_payout_in_cents        :integer
#  token                           :string           not null
#  user_agent                      :string
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  referral_link_id                :integer          not null
#  referred_account_id             :integer
#  referred_payout_transaction_id  :integer
#  referred_user_id                :integer
#  referrer_payout_transaction_id  :integer
#
# Indexes
#
#  for_processing_on_index                                 (invalidated_at,expired_at,converted_full_at,processed_at,process_on)
#  index_referral_logs_on_expired_at_and_referred_user_id  (expired_at,referred_user_id)
#  index_referral_logs_on_flagged_at                       (flagged_at)
#  index_referral_logs_on_invalidated_at                   (invalidated_at)
#  index_referral_logs_on_process_on_and_processed_at      (process_on,processed_at)
#  index_referral_logs_on_referral_link_id                 (referral_link_id)
#  index_referral_logs_on_referred_user_id                 (referred_user_id)
#  index_referral_logs_on_token                            (token)
#  index_referral_logs_on_token_and_expired_at             (token,expired_at)
#  index_referral_logs_on_token_and_ip_address_and_os      (token,ip_address,os)
#  partially_converted_index                               (expired_at,converted_at,converted_full_at)
#
require 'rails_helper'

RSpec.describe ReferralLog, type: :model do
  let(:referral_offer) do
    create :referral_offer,
           day_limit_from_conversion_to_payout: 5,
           day_limit_from_impression_to_conversion_trigger: 2
  end

  describe '#impression_expired?' do
    let!(:log) { create :referral_log, referral_offer: referral_offer }

    it 'returns false' do
      expect(log.impression_expired?).to be false
    end

    context 'when the log was created long ago (past conversion limit)' do
      let!(:log) do
        create :referral_log,
               created_at: 3.days.ago,
               referral_offer: referral_offer
      end

      it 'returns true' do
        expect(log.impression_expired?).to be true
      end
    end
  end

  describe '#conversion_expired?' do
    let!(:log) do
      create :referral_log,
             converted_at: 5.days.ago,
             referral_offer: referral_offer
    end

    it 'returns false' do
      expect(log.conversion_expired?).to be false
    end

    context 'when the log was converted long ago (past payout limit)' do
      let!(:log) do
        create :referral_log,
               converted_at: 10.days.ago,
               referral_offer: referral_offer
      end

      it 'returns true' do
        expect(log.conversion_expired?).to be true
      end
    end
  end

  describe '#eligible_for_processing' do
    let!(:processable) do
      create :referral_log, :converted_full, process_on: Date.current
    end
    let!(:processable_yesterday) do
      create :referral_log, :converted_full, process_on: 1.day.ago
    end
    let!(:processed) do
      create :referral_log,
             :converted_full,
             :processed,
             process_on: Date.current
    end
    let!(:invalid) { create :referral_log, :invalid, process_on: Date.current }
    let!(:deactivated_link) do
      create :referral_log, :deactivated_link, process_on: Date.current
    end
    let!(:consumed_link) do
      create :referral_log, :consumed_link, process_on: Date.current
    end
    let!(:unconverted) do
      create :referral_log, :claimed, process_on: Date.current
    end

    it 'returns only valid, active, unprocessed referral logs' do
      expect(described_class.eligible_for_processing).to contain_exactly(
        processable,
        processable_yesterday
      )
    end
  end
end
