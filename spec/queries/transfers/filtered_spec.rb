require 'rails_helper'

RSpec.describe Transfers::Filtered do
  let!(:user) { create :user, :with_partner }
  let(:account) do
    create(:account, owners: [user, user.onboarding_partner])
  end
  let(:filter) { 'current_and_future' }

  subject { described_class.new(user:, filter:, account:) }

  describe '#transfers' do
    let(:rt) do
      create :recurring_transfer, frequency: 'weekly', account:
    end
    context 'with no data' do
      let(:xfer) { nil }

      it 'returns an empty array' do
        expect(subject.transfers).to eq []
      end
    end

    context 'with a variety of paysomeone and other transfers' do
      let!(:automation) { create :automation, account:, source: rt }

      let!(:fee_transfer) do
        create :transfer,
               :fee,
               creator: user,
               account:,
               status: 'sent',
               processed_at: 1.day.ago,
               transaction_appeared_at: 1.day.ago
      end

      let!(:transfer_for_automation) do
        create :transfer,
               :ach_debit,
               creator: user,
               account:,
               recurring_transfer: rt,
               process_on: 2.days.from_now,
               status: 'hold'
      end
      let!(:unprocessed_astra_transfer) do
        create :transfer,
               :astra,
               creator: user,
               account:,
               status: 'pending'
      end

      let!(:processed_astra_transfer) do
        create :transfer,
               :astra,
               creator: user,
               account:,
               status: 'pending',
               processed_at: Time.current,
               transaction_appeared_at: Time.current
      end

      let!(:processed_and_sent_astra_transfer) do
        create :transfer,
               :astra,
               creator: user,
               account:,
               status: 'sent',
               transaction_appeared_at: Time.current
      end

      let!(:scheduled_check) do
        create :transfer,
               :check,
               :paysomeone,
               creator: user,
               account:,
               process_on: 2.days.from_now,
               status: 'hold'
      end
      let!(:unsent_check) do
        create :transfer,
               :paysomeone,
               :check,
               creator: user,
               account:,
               status: 'pending'
      end

      let!(:sent_but_pending_tx_check) do
        create :transfer,
               :paysomeone,
               :check,
               creator: user,
               account:,
               processed_at: Time.current,
               status: 'sent'
      end

      let!(:sent_check) do
        create :transfer,
               :paysomeone,
               :check,
               :with_tx,
               creator: user,
               account:,
               processed_at: Time.current,
               completion_estimate: 2.days.from_now,
               status: 'sent'
      end
      let!(:cleared_check) do
        create :transfer,
               :paysomeone,
               :check,
               :with_tx,
               creator: user,
               account:,
               processed_at: 1.day.ago,
               completion_estimate: Date.current,
               status: 'cleared'
      end
      let!(:bad_check) do
        create :transfer,
               :paysomeone,
               :check,
               :with_tx,
               processed_at: 30.days.ago,
               creator: user,
               account:,
               status: 'expired'
      end

      context 'upcoming' do
        it 'includes unprocessed' do
          expect(subject.transfers.map(&:id)).to contain_exactly(
            unprocessed_astra_transfer.id,
            scheduled_check.id,
            unsent_check.id
          )
        end
      end

      context 'history' do
        let(:filter) { 'history' }

        it 'includes processed or errored transfers' do
          expect(subject.transfers.map(&:id)).to contain_exactly(
            sent_check.id,
            bad_check.id,
            cleared_check.id,
            processed_astra_transfer.id,
            processed_and_sent_astra_transfer.id
          )
        end
      end

      context 'pending' do
        let(:filter) { 'pending' }

        it 'includes processed transfers with no transaction' do
          expect(subject.transfers.map(&:id)).to contain_exactly(
            sent_but_pending_tx_check.id
          )
        end
      end
    end
  end
end
