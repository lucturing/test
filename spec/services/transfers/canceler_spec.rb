require 'rails_helper'

RSpec.describe Transfers::Canceler do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:goal) { create(:goal, creator: user, account: account) }
  let(:cp) { create(:counterparty, account: account, creator: user) }
  let(:xfer) do
    create :transfer, creator: user, account: account, to: goal, from: cp
  end

  subject { described_class.new(transfer: xfer) }

  describe '#process' do
    pending 'add some examples'
  end
end
