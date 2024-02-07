require 'rails_helper'

RSpec.describe Astra::Cards::Creator, :include_vault_client do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }

  subject { described_class.new(user: user, **args) }

  describe '#process' do
    let(:args) do
      {
        tokenized_card_number: 'tkn_1234567890',
        tokenized_card_security_code: 'tkn_0987654321',
        expiration_date: (Date.today + 1.year).beginning_of_month,
        first_name: 'John',
        last_name: 'Doe',
        street_line_1: '123 Main St',
        street_line_2: 'Apt 1',
        city: 'Anytown',
        state: 'NY',
        zip_code: '12345'
      }
    end

    it 'creates a counterparty' do
      result = subject.process
      expect(result).to be_kind_of(Counterparty)
      expect(result).to be_persisted
    end

    pending 'errors and verification of created counterparty'
  end
end
