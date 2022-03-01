require 'rails_helper'

RSpec.describe Accounts::ChargeOff::Creator do
  let(:account) { create(:account, last_current_balance: 100_000) }
  let(:admin) { create(:admin) }

  let(:subject) { described_class.new(account: account, cx_admin: admin) }

  describe '#create_charge_off' do
    context 'with a balance above 0' do
      it 'creates an internal adjustment' do
        expect(InternalAdjustment).to receive(:create)
        subject.create_charge_off
      end
    end
  end
end
