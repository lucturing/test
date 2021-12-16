require 'rails_helper'

RSpec.describe Transfers::Filtered do
  let!(:user) { create :user, :with_partner }
  let(:account) { create(:account, :miser, owners: [user, user.partner]) }
  let(:other_account) { create(:account, owners: [user, user.partner]) }
  let(:filter) { 'current_and_future' }

  subject { described_class.new(user: user, filter: filter) }

  describe '#transfers' do
    context 'with no data' do
      let(:xfer) { nil }

      it 'returns an empty array' do
        expect(subject.transfers).to eq []
      end
    end

    context 'with a variety of paysomeone and other transfers' do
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
          expect(subject.transfers).to contain_exactly(
            scheduled_check,
            unsent_check
          )
        end
      end

      context 'history' do
        let(:filter) { 'history' }

        it 'includes processed or errored transfers' do
          expect(subject.transfers).to contain_exactly(bad_check, cleared_check)
        end
      end

      context 'pending' do
        let(:filter) { 'pending' }

        it 'includes sent check transfers with TXes associated' do
          expect(subject.transfers).to contain_exactly(
            sent_check,
            sent_but_pending_tx_check
          )
        end
      end
    end
  end
end
