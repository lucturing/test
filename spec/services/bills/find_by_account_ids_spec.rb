require 'rails_helper'

RSpec.describe Bills::FindByAccountIds do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  subject { described_class.new(user: user, account_ids: [account.id]) }

  describe '#results' do
    context 'with no bills' do
      it 'returns expected' do
        expect(subject.results).to eq []
      end
    end

    context 'with bills linked to user account' do
      let!(:bill) { create :bill, account: account }

      it 'returns the bills the user has access to' do
        expect(subject.results).to eq [bill]
      end
    end

    context "with bills linked to a another users' account" do
      let(:account) { create :account }
      let!(:bill) { create :bill, account: account }

      it 'returns nothing since the user doesnt have access' do
        expect(subject.results).to eq []
      end
    end
  end
end
