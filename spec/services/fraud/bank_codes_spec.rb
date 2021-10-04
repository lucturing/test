require 'rails_helper'

RSpec.describe Fraud::BankCodes do
  describe '#explanation' do
    it 'returns a human-readable reason for a known code' do
      expect(described_class.explanation('BAC')).to eq 'account reported closed'
      expect(
        described_class.explanation('BIA')
      ).to eq 'invalid or suspicious account number'
    end

    it 'returns the provided value for unknown codes' do
      expect(described_class.explanation('BBQ')).to eq 'BBQ'
    end
  end
end
