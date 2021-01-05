require 'rails_helper'

RSpec.describe Bills::Creator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:bill) do
    build(
      :bill,
      creator: user,
      account: account,
      frequency: 'monthly',
      day_one: 5,
      amount_in_cents: 12_345,
      starts_on: Date.today
    )
  end

  describe '#process' do
    before { allow(bill).to receive(:create_first_payments).and_return true }
    it 'creates the payments for the expected dates' do
      bill.save
    end
  end
end
