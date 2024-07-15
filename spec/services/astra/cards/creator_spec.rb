require 'rails_helper'

RSpec.describe Astra::Cards::Creator, :include_vault_client do
  let!(:user) { create :user, :with_profile, :registered_with_astra }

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

    it 'creates a counterparty', :aggregate_failures do
      result = subject.process
      expect(subject.errors).to be_empty
      expect(result).to be_kind_of(Counterparty)
      expect(result).to be_persisted
    end

    describe 'errors and verification of created counterparty' do
      context 'when CVV is missing' do
        let(:args) { super().except(:tokenized_card_security_code) }

        it 'returns an error' do
          subject.process
          expect(subject.errors).to include(
            field: :card_security_code,
            error: 'Card security code is required'
          )
        end
      end
    end
  end
end
