require 'rails_helper'

RSpec.describe Fraud::AccountTypes do
  describe '#coerce' do
    it 'returns the Sardine-sanctioned value for known types' do
      expect(described_class.coerce('checking')).to eq 'checking'
      expect(described_class.coerce('savings')).to eq 'saving'
      expect(described_class.coerce('saving')).to eq 'saving'
    end

    it 'returns the Sardine-sactioned value for unknown types' do
      expect(described_class.coerce('investment')).to eq 'other'
    end
  end
end
