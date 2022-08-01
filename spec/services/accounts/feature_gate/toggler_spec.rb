require 'rails_helper'

RSpec.describe Accounts::FeatureGate::Toggler do
  let(:default_bank_features) { %w[billpay_ach check_issue wires] }

  let(:account) { create(:account) }

  let(:feature) { 'mrdc' }
  let(:subject) { described_class.new(account: account, feature: feature) }

  let(:process) { subject.process }

  describe '#process' do
    it 'enables the feature' do
      ft = account.bank_features.find_by(name: feature)
      ft.disable!
      expect(ft.active?).to eq false
      subject.process
      expect(ft.reload.active?).to eq true
    end

    it 'removes the feature' do
      ft = account.bank_features.find_by(name: feature)
      ft.enable!
      expect(ft.active?).to eq true
      subject.process
      expect(ft.reload.active?).to eq false
    end
  end
end
