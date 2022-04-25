require 'rails_helper'

RSpec.describe Namers::Transfers::Wire do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:counterparty) do
    create(:counterparty, creator: user, name: 'Bank', payment_method: 'wire')
  end
  let(:xfer) do
    create(
      :transfer,
      from: account,
      to: counterparty,
      creator: user,
      amount_in_cents: 10_000
    )
  end

  let(:subject) { described_class.new(transfer: xfer) }

  describe '#name' do
    it 'returns the correct name' do
      expect(subject.name).to eq 'sent funds to Bank'
    end
  end
end
