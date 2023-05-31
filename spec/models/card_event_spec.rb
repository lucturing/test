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
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  card_id                  :bigint           not null
#  external_bank_id         :string
#  external_card_id         :string           not null
#  external_id              :string           not null
#  external_org_id          :string
#  merchant_id              :integer
#  trace_id                 :string
#  tran_event_id            :bigint
#  tran_id                  :bigint
#
# Indexes
#
#  index_card_events_on_card_id            (card_id)
#  index_card_events_on_eligible_fee_type  (eligible_fee_type)
#  index_card_events_on_external_id        (external_id) UNIQUE
#  index_card_events_on_merchant_id        (merchant_id)
#  index_card_events_on_trace_id           (trace_id)
#  index_card_events_on_tran_event_id      (tran_event_id)
#  index_card_events_on_tran_id            (tran_id)
#
require 'rails_helper'

RSpec.describe CardEvent, type: :model do
  subject { create :card_event }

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

      it 'is a string representation of the merchant location' do
        expect(subject.merchant_location).to eq 'New Bork, NJ 12345 US'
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

  describe '#assess_fee' do
    it 'is called on create' do
      ce = build(:card_event)
      expect(ce).to receive(:assess_fee)
      ce.save
    end

    it 'generates a charge and enqueues the charging when a fee is needed' do
      subject.atm_network_fee_in_cents = 500
      subject.set_fee_type
      fee = build(:internal_adjustment)
      expect(fee).to receive(:process)
      charger = InternalAdjustments::ChargeCreator.new(source: subject)
      expect(charger).to receive(:process).and_return fee
      expect(InternalAdjustments::ChargeCreator).to receive(:new).with(
        source: subject
      ).and_return charger
      subject.assess_fee
    end

    it 'skips charging the fee when instructed to skip' do
      subject.atm_network_fee_in_cents = 500
      subject.skip_fees = true
      subject.set_fee_type
      expect(subject.eligible_fee_type).to_not eq 'none'
      expect(InternalAdjustments::ChargeCreator).to_not receive(:new)
      subject.assess_fee
    end

    it 'doesnt do any charging if not eligible' do
      subject.eligible_fee_type = 'none'
      expect(InternalAdjustments::ChargeCreator).to_not receive(:new)
      subject.assess_fee
    end

    it 'doesnt do any charging if status is denied' do
      subject.status = 'denied'
      subject.foreign_transaction = true
      expect(InternalAdjustments::ChargeCreator).to_not receive(:new)
      subject.assess_fee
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
