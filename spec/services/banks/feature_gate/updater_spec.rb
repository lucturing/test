require 'rails_helper'

RSpec.describe Banks::FeatureGate::Updater do
  let(:bank) do
    create :bank,
           physical_cards: true,
           virtual_cards: true,
           wires: true,
           mrdc: false,
           check_issue: true,
           billpay_ach: true
  end

  subject { described_class.new(bank: bank, feature: :wires) }

  describe '#process' do
    let(:feature) { :wires }
    let!(:unqualifiable_account) do
      create(:account, :without_features, bank: bank)
    end
    let!(:qualifiable_account) do
      create(:account, :without_features, bank: bank)
    end

    before do
      allow(Accounts::FeatureGate::Qualifier).to receive(:new)
        .with(account: unqualifiable_account)
        .and_return(
          instance_double('Accounts::FeatureGate::Qualifier', qualified?: false)
        )

      allow(Accounts::FeatureGate::Qualifier).to receive(:new)
        .with(account: qualifiable_account)
        .and_return(
          instance_double('Accounts::FeatureGate::Qualifier', qualified?: true)
        )
    end

    it 'adds the specified feature to qualifying accounts' do
      expect(
        unqualifiable_account.bank_features.find_by(name: 'wires').active?
      ).to eq false
      expect(
        qualifiable_account.bank_features.find_by(name: 'wires').active?
      ).to eq false
      subject.process
      expect(
        unqualifiable_account.bank_features.find_by(name: 'wires').active?
      ).to eq false
      expect(
        qualifiable_account.bank_features.find_by(name: 'wires').active?
      ).to eq true
    end
  end
end
