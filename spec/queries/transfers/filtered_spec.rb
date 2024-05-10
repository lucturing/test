require 'rails_helper'

RSpec.describe Transfers::Filtered do
  let!(:user) { create :user, :with_partner }
  let(:account) do
    create(:account, :miser, owners: [user, user.onboarding_partner])
  end
  let(:filter) { 'current_and_future' }

  subject { described_class.new(user: user, filter: filter, account: account) }

  describe '#transfers' do
    let(:rt) do
      create :recurring_transfer, frequency: 'weekly', account: account
    end
    context 'with no data' do
      let(:xfer) { nil }

      it 'returns an empty array' do
        expect(subject.transfers).to eq []
      end
    end

    context 'with a variety of paysomeone and other transfers' do
      let!(:automation) { create :automation, account: account, source: rt }

      let!(:transfer_for_automation) do
        create :transfer,
               :ach_debit,
               creator: user,
               account: account,
               recurring_transfer: rt,
               process_on: 2.days.from_now,
               status: 'hold'
      end
      let!(:unprocessed_astra_transfer) do
        create :transfer,
               :astra,
               creator: user,
               account: account,
               status: 'pending'
      end

      let!(:processed_astra_transfer) do
        create :transfer,
               :astra,
               creator: user,
               account: account,
               status: 'pending',
               transaction_appeared_at: Time.current
      end

      let!(:processed_and_sent_astra_transfer) do
        create :transfer,
               :astra,
               creator: user,
               account: account,
               status: 'sent',
               transaction_appeared_at: Time.current
      end

      let!(:scheduled_check) do
        create :transfer,
               :check,
               :paysomeone,
               creator: user,
               account: account,
               process_on: 2.days.from_now,
               status: 'hold'
      end
      let!(:unsent_check) do
        create :transfer,
               :check,
               :paysomeone,
               creator: user,
               account: account,
               status: 'pending'
      end

      let!(:sent_but_pending_tx_check) do
        create :transfer,
               :check,
               :paysomeone,
               creator: user,
               account: account,
               status: 'sent'
      end

      let!(:sent_check) do
        create :transfer,
               :paysomeone,
               :check,
               :with_tx,
               creator: user,
               account: account,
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
               account: account,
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
               account: account,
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
          expect(subject.transfers).to contain_exactly(
            sent_check,
            bad_check,
            cleared_check,
            processed_astra_transfer,
            processed_and_sent_astra_transfer
          )
        end
      end

      context 'pending' do
        let(:filter) { 'pending' }

        it 'includes processed transfers with no transaction' do
          expect(subject.transfers).to contain_exactly(
            sent_but_pending_tx_check
          )
        end
      end
    end
  end
end
