require 'rails_helper'

RSpec.describe ScheduledTransfers::Schedule do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:counterparty) { create(:counterparty, creator: user) }
  let(:xfer) do
    build(
      :scheduled_transfer,
      from: counterparty,
      to: account,
      creator: user,
      frequency: 'onetime',
      day_one: 5,
      month_one: 6
    )
  end

  let(:subject) { described_class.new(scheduled_transfer: xfer) }

  describe '#new' do
    it 'expects an argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect {
        described_class.new(scheduled_transfer: xfer)
      }.to_not raise_error
    end
  end
end
