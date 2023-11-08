# == Schema Information
#
# Table name: card_events
#
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  atm_network              :string
#  atm_network_fee_in_cents :integer
#  clean_name               :string
#  currency                 :string
#  decline_reason           :string
#  eligible_fee_type        :string           default("none"), not null
#  enriched_at              :datetime
#  external_created_at      :datetime
#  external_updated_at      :datetime
#  foreign_transaction      :boolean          default(FALSE), not null
#  message_type             :string           not null
#  network                  :string
#  network_created_at       :datetime
#  owner_notified_at        :datetime
#  pan_entry_mode           :string
#  pin_present              :boolean
#  processor                :string
#  skip_fees                :boolean          default(FALSE), not null
#  status                   :string           not null
#  token_requestor_name     :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  card_id                  :bigint           not null
#  external_bank_id         :string
#  external_card_id         :string           not null
#  external_id              :string           not null
#  external_org_id          :string
#  merchant_id              :integer
#  token_reference_id       :string
#  token_requestor_id       :string
#  trace_id                 :string
#  tran_event_id            :bigint
#  tran_id                  :bigint
#
# Indexes
#
#  index_card_events_on_card_id             (card_id)
#  index_card_events_on_eligible_fee_type   (eligible_fee_type)
#  index_card_events_on_external_id         (external_id) UNIQUE
#  index_card_events_on_merchant_id         (merchant_id)
#  index_card_events_on_token_reference_id  (token_reference_id)
#  index_card_events_on_trace_id            (trace_id)
#  index_card_events_on_tran_event_id       (tran_event_id)
#  index_card_events_on_tran_id             (tran_id)
#
require 'rails_helper'

RSpec.describe CardEvent, type: :model do
  subject { create(:card_event).reload }

  describe '#merchant_location' do
    context 'when merchant is blank' do
      it 'is nil' do
        expect(subject.merchant_location).to be_nil
      end
    end

    context 'when merchant exists' do
      subject do
        create :card_event,
               merchant:
                 create(
                   :merchant,
                   city: 'New Bork',
                   state: 'NJ',
                   postal_code: '12345'
                 )
      end

      it 'returns "online" when card_present is false on trace' do
        expect(subject.merchant_location).to eq 'Online'
      end

      context 'when card_present on related trace is true' do
        before { subject.trace.update(card_present: true) }

        it 'is a string representation of the merchant location' do
          expect(subject.merchant_location).to eq 'New Bork, NJ 12345 US'
        end
      end
    end
  end

  describe '#is_out_of_network_atm?' do
    it 'returns true if the atm network fee is more than $0' do
      subject.update(atm_network_fee_in_cents: 500)
      expect(subject.is_out_of_network_atm?).to eq true
    end

    it 'returns false if the atm network fee is nil' do
      expect(subject.atm_network_fee_in_cents).to eq nil
      expect(subject.is_out_of_network_atm?).to eq false
    end

    it 'returns false if the atm network fee is $0' do
      subject.update(atm_network_fee_in_cents: 0)
      expect(subject.is_out_of_network_atm?).to eq false
    end
  end

  describe '#set_fee_type' do
    subject { build :card_event }

    it 'is called on create' do
      expect(subject).to receive(:set_fee_type)
      subject.save
    end

    # Now handled by Trace
    # it 'sets foreign out-of-network atm fee code when necessary' do
    #   subject.atm_network_fee_in_cents = 200
    #   subject.foreign_transaction = true
    #   subject.save
    #   expect(
    #     subject.eligible_fee_type
    #   ).to eq Fee::FOREIGN_OUT_OF_NETWORK_ATM_KEY
    # end

    it 'sets out-of-network atm fee code when necessary' do
      subject.atm_network_fee_in_cents = 200
      subject.save
      expect(subject.eligible_fee_type).to eq Fee::OUT_OF_NETWORK_ATM_KEY
    end

    # Now handled by Trace
    # it 'sets foreign transaction fee code when necessary' do
    #   subject.foreign_transaction = true
    #   subject.save
    #   expect(subject.eligible_fee_type).to eq Fee::FOREIGN_TRANSACTION_KEY
    # end

    it 'sets none fee code by default' do
      subject.save
      expect(subject.eligible_fee_type).to eq Fee::NONE_KEY
    end
  end

  describe 'after_save callback' do
    let(:user) { create :user, :with_partner, :with_account }
    let(:account) { user.accounts.first }
    let(:card) { create :card, user: user, account: account }
    subject { build :card_event, decline_reason: decline_reason, card: card }

    describe '#recalculate_user_engagement_profile' do
      include ActiveJob::TestHelper

      context 'card event is decline-related' do
        let(:decline_reason) { 'Transfer Not Permitted' }

        it 'kicks off an engagement profile recalc job for the card user' do
          expect { subject.save }.to(
            have_enqueued_job(Engagement::UserProfileUpdaterJob).with(
              user_id: user.id
            )
          )
        end
      end

      context 'card event is not decline-related' do
        let(:decline_reason) { nil }

        it 'does not kick off an engagement profile recalc job' do
          expect { subject.save }.to_not(
            have_enqueued_job(Engagement::UserProfileUpdaterJob)
          )
        end
      end

      after do
        clear_enqueued_jobs
        clear_performed_jobs
      end
    end
  end
end
