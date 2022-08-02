require 'rails_helper'

RSpec.describe Tiers::Disablers::DirectDeposit do
  let!(:account) { create(:account) }
  let(:subject) { described_class.new(obj: account) }

  describe '#process' do
    it 'disables the expected features' do
      expect(account.bank_features.find_by(name: 'mrdc').active?).to eq true
      expect(account.bank_features.find_by(name: 'wires').active?).to eq true
      subject.process
      expect(account.bank_features.find_by(name: 'mrdc').active?).to eq false
      expect(account.bank_features.find_by(name: 'wires').active?).to eq false
    end
  end
end
