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
    end

    context 'user has funded the account' do
      it 'depends'
    end
  end
end
