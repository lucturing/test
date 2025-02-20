require 'rails_helper'

RSpec.describe Users::BillReserveOnboardingStatusDeriver do
  let(:user) { create(:user) }
  let(:account) { create :account, owners: [user] }
  let(:subject) { described_class.new(user:, account:) }

  describe '#status' do
    context 'user has not funded the account' do
      context 'no bills have been created' do
        it 'returns "no_bills"' do
          expect(subject.status).to eq(described_class::NO_BILLS)
        end
      end

      context 'one bill has been created' do
        let!(:bill) { create :bill, reserve_mode: 'manual', account: }

        it 'returns "one_bill"' do
          expect(subject.status).to eq(described_class::ONE_BILL)
        end
      end

      context 'multiple bills have been created' do
        let!(:bills) { create_list :bill, 2, reserve_mode: 'manual', account: }

        it 'returns "unfunded_bills"' do
          expect(subject.status).to eq(described_class::UNFUNDED_BILLS)
        end
      end

      context 'multiple bills have been created and are funded' do
        let!(:bills) do
          create_list :bill, 2, :funded, reserve_mode: 'manual', account:
        end

        it 'returns nil' do
          expect(subject.status).to be_nil
        end
      end

      context 'bills are funded and suggestions exist' do
        let!(:bills) do
          create_list :bill, 2, :funded, reserve_mode: 'manual', account:
        end
        let!(:suggestions) do
          create :recurring_item_stream, flow: 'bill', source: account
        end

        it 'returns "bill_identifier"' do
          expect(subject.status).to eq described_class::BILL_IDENTIFIER
        end
      end
    end

    context 'user has funded the account' do
      it 'depends'
    end
  end
end
