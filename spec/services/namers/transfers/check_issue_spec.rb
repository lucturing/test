require 'rails_helper'

RSpec.describe Namers::Transfers::CheckIssue do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:counterparty) do
    create(
      :counterparty,
      creator: user,
      name: 'Larry Landlord',
      payment_method: :check,
      context: 'paysomeone'
    )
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
    context 'when funds are drafted' do
      it 'returns the correct name for a check' do
        expect(subject.name).to eq 'sent check to Larry Landlord'
      end
    end

    context 'when funds are put back in the account' do
      let(:tx) do
        create(:tran, account: account, transfer: xfer, amount_in_cents: 10_000)
      end

      let(:subject) { described_class.new(transfer: xfer, tx: tx) }

      it 'returns the correct name for an expired check' do
        xfer.update(status: 'expired')
        expect(subject.name).to eq 'Expired check — Larry Landlord'
      end

      it 'returns the correct name for a dishonored check' do
        xfer.update(status: 'dishonored')
        expect(subject.name).to eq 'Dishonored check — Larry Landlord'
      end
    end
  end
end
