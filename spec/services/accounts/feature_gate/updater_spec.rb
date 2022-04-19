require 'rails_helper'

RSpec.describe Accounts::FeatureGate::Updater do
  let(:bank) do
    create :bank,
           physical_cards: true,
           virtual_cards: true,
           wires: true,
           mrdc: false,
           check_issue: true,
           billpay_ach: true
  end

  describe '#process' do
    let(:feature) { :wires }
    let!(:already_qualified_account) do
      create :account, bank: bank, enabled_bank_features: [:wires]
    end
    let!(:unqualifiable_account) do
      create :account, bank: bank, enabled_bank_features: []
    end
    let!(:qualifiable_account) do
      create :account, bank: bank, enabled_bank_features: []
    end
    let!(:other_qualifiable_account) do
      create :account, bank: bank, enabled_bank_features: []
    end

    before do
      allow(Accounts::FeatureGate::Wires).to receive(:new)
        .with(account: unqualifiable_account)
        .and_return(
          instance_double('Accounts::FeatureGate::Wires', qualified?: false)
        )

      allow(Accounts::FeatureGate::Wires).to receive(:new)
        .with(account: qualifiable_account)
        .and_return(
          instance_double('Accounts::FeatureGate::Wires', qualified?: true)
        )
      allow(Accounts::FeatureGate::Wires).to receive(:new)
        .with(account: other_qualifiable_account)
        .and_return(
          instance_double('Accounts::FeatureGate::Wires', qualified?: true)
        )
    end

    it 'runs all bank features when no feature specified' do
      expect(qualifiable_account.enabled_bank_features).to eq []
      processor =
        Accounts::FeatureGate::Updater.new(account: qualifiable_account)
      processor.process
      expect(qualifiable_account.reload.enabled_bank_features).to match_array(
        %w[wires physical_cards virtual_cards check_issue]
      )
    end

    it 'adds the specified feature to qualifying accounts' do
      expect do
        described_class.new(account: unqualifiable_account, feature: :wires)
          .process
      end.to_not(change { unqualifiable_account.reload.enabled_bank_features })

      expect do
        described_class.new(account: qualifiable_account, feature: :wires)
          .process
      end.to(
        change { qualifiable_account.reload.enabled_bank_features }
          .from([])
          .to(['wires'])
      )

      expect do
        described_class.new(account: other_qualifiable_account, feature: :wires)
          .process
      end.to(
        change { other_qualifiable_account.reload.enabled_bank_features }
          .from([])
          .to(['wires'])
      )
    end

    it 'creates a system log' do
      described_class.new(account: qualifiable_account, feature: :wires).process

      expect(SystemLog.last).to have_attributes(
        context: 'info',
        event: 'feature_gate_enabled',
        object: qualifiable_account,
        message:
          "Feature 'wires' enabled for account ##{qualifiable_account.id}",
        data: {
          'account_ids' => [qualifiable_account.id]
        }
      )
    end
  end
end
