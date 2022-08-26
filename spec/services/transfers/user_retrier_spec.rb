require 'rails_helper'

RSpec.describe Transfers::UserRetrier do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let(:nowish) { Time.current.beginning_of_minute }
  subject { described_class.new(transfer: transfer, user: user) }

  describe '#process' do
    context 'transfer is retryable by user' do
      let(:transfer) do
        create :transfer,
               :paysomeone,
               :ach_credit,
               status: :canceled,
               processed_at: 1.day.ago,
               creator: user
      end

      it 'retries the transfer' do
        Timecop.freeze(nowish) do
          expect(subject.process).to eq transfer
          expect(transfer).to have_attributes(processed_at: nowish)
        end
      end
    end

    context 'transfer is not retryable by user' do
      let(:transfer) do
        create :transfer, :paysomeone, :ach_credit, status: :hold, creator: user
      end

      it 'returns false & has errors' do
        expect(subject.process).to be false
        expect(subject.errors).to eq ['Transfer is not retryable.']
      end
    end
  end
end
