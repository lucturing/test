require 'rails_helper'

RSpec.describe Fraud::DeterministicHash do
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }

  let(:my_secret) { 'i eat glue' }

  let(:subject) { described_class.new(value: my_secret) }

  describe '#hashed_value' do
    it 'returns the hashed value' do
      hashed_value = subject.hashed_value
      expect(hashed_value).to_not eq my_secret
      expect(hashed_value).to eq Fraud::DeterministicHash.new(value: my_secret)
           .hashed_value
    end
  end
end
