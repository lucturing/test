require 'rails_helper'

RSpec.describe Namers::Transfers::Ach do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:counterparty) do
    create(
      :counterparty,
      creator: user,
      name: 'Bank',
      plaid_institution_name: 'Bank'
    )
  end
  let(:xfer) do
    create(
      :transfer,
      from: counterparty,
      to: account,
      creator: user,
      amount_in_cents: 10_000
    )
  end
  let(:goal) { create(:goal, creator: user, account: account) }

  let(:subject) { described_class.new(transfer: xfer) }

  describe '#name' do
    context 'for a credit transfer' do
      it 'returns the correct name' do
        expect(subject.name).to eq 'added funds to Available to Spend'
      end
    end

    context 'for a debit transfer' do
      it 'returns the correct name' do
        xfer.update(from: account, to: counterparty)
        expect(subject.name).to eq 'sent funds to Bank'
      end
    end

    context 'for a credit transfer with multiple disbursements' do
      let!(:disbursement) do
        Disbursement.create(
          source: xfer,
          creator: user,
          effects: [{ to_id: goal.id, to_type: 'Goal', amount_in_cents: 2500 }]
        )
      end
      it 'returns the correct name' do
        expect(subject.name).to eq 'added funds to Available to Spend'
      end
    end

    context 'for paysomeone' do
      let(:counterparty) do
        create(
          :counterparty,
          creator: user,
          name: 'Larry Landlord',
          context: 'paysomeone'
        )
      end

      let(:xfer) do
        create(
          :transfer,
          from: account,
          to: counterparty,
          creator: user,
          amount_in_cents: 10_000,
          context: 'paysomeone'
        )
      end

      it 'returns the correct name for a debit transfer' do
        expect(subject.name).to eq 'sent ACH to Larry Landlord'
      end
    end
  end
end
