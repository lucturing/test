require 'rails_helper'

RSpec.describe Accounts::FeatureGate::BillpayAch do
  let(:account) { create :account }

  subject { described_class.new(account:) }

  describe '#qualified' do
    it 'is true' do
      expect(subject.qualified?).to be true
    end
  end
end
