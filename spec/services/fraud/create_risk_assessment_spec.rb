require 'rails_helper'

RSpec.describe Fraud::CreateRiskAssessment do
  let!(:transfer) { create :transfer }

  describe '#process' do
    it 'does not process a credit transfer'
    it 'does not process a non-ACH transfer'
    it 'does not process unless counterparty info can be loaded'
    it 'sends the correct information to the API'

    context 'API success' do
      it 'creates a risk assessment record for this transfer'
    end

    context 'API success' do
      it 'creates an error log'
    end
  end
end
