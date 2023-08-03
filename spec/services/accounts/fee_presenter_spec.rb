require 'rails_helper'

RSpec.describe Accounts::FeePresenter do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  subject { described_class.new(account: account) }

  describe '#present' do
    it 'returns the fees for the account' do
      expect(subject.present).to contain_exactly(
        OpenStruct.new(id: 'wire_fee', amount_in_cents: 2000),
        OpenStruct.new(id: 'card_replacement_fee', amount_in_cents: 500),
        OpenStruct.new(id: 'check_issue_fee', amount_in_cents: 300),
        OpenStruct.new(id: 'premium_taxes_fee', amount_in_cents: 2000),
        OpenStruct.new(id: 'out_of_network_atm_fee', amount_in_cents: 250),
        OpenStruct.new(
          id: 'foreign_out_of_network_atm_fee',
          amount_in_cents: 250
        ),
        OpenStruct.new(
          id: 'foreign_transaction_fee_percent',
          amount_in_cents: 0.0275
        )
      )
    end

    context 'with a vip account' do
      let!(:account) { create :account, :vip }

      it 'returns $0 for the check issue fee' do
        expect(subject.present).to include(
          OpenStruct.new(id: 'check_issue_fee', amount_in_cents: 0)
        )
      end
    end
  end
end
