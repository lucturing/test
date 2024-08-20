require 'rails_helper'

RSpec.describe Accounts::FeatureGate::Wires do
  let(:account) { create :account }

  subject { described_class.new(account:) }

  describe '#qualified' do
    it 'is false' do
      expect(subject.qualified?).to be false
    end
  end
end
