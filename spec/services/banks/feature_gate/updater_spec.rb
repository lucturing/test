require 'rails_helper'

RSpec.describe Banks::FeatureGate::Updater do
  let(:bank) do
    create :bank,
           physical_cards: true,
           virtual_cards: true,
           wires: true,
           mrdc: false,
           billpay_check: true,
           billpay_ach: true
  end

  subject { described_class.new(bank: bank, feature: :wires) }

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

    it 'adds the specified feature to qualifying accounts' do
      expect { subject.process }.to change {
          [
            unqualifiable_account.reload.enabled_bank_features,
            qualifiable_account.reload.enabled_bank_features,
            other_qualifiable_account.reload.enabled_bank_features
          ]
        }
        .from([[], [], []])
        .to([[], %w[wires], %w[wires]])
    end

    it 'creates a system log' do
      subject.process

      expect(SystemLog.last).to have_attributes(
        context: 'info',
        event: 'feature_gate_enabled',
        object: bank,
        message: "Feature 'wires' enabled for qualified #{bank.name} accounts",
        data: {
          'account_ids' =>
            a_collection_containing_exactly(
              qualifiable_account.id,
              other_qualifiable_account.id
            )
        }
      )
    end
  end
end
