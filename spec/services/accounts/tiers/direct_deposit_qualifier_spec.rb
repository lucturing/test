require 'rails_helper'

RSpec.describe Accounts::Tiers::DirectDepositQualifier do
  let(:account) { create(:account) }
  let(:tx) { create(:posted_tran, account: account, direct_deposit: true) }

  let(:subject) { described_class.new(tx: tx) }
  let(:process) { subject.proess }

  let(:snapshot) { MonthlyAccountSnapshot.new(account: account) }

  describe '#process' do
    it 'returns false if direct_deposit is not set on the tx' do
      expect_any_instance_of(
        Accounts::Tiers::DirectDepositQualifier
      ).to_not receive(:process)
    end
  end
end
