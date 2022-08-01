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
    let!(:unqualifiable_account) do
      create :account, :without_features, bank: bank
    end
    let!(:qualifiable_account) do
      create :account, :without_features, bank: bank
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
    end

    it 'runs all bank features when no feature specified' do
      qualifiable_account.bank_features.destroy_all
      processor =
        Accounts::FeatureGate::Updater.new(account: qualifiable_account)
      processor.process
      expect(
        qualifiable_account.reload.bank_features.active.pluck(:name)
      ).to match_array(%w[wires physical_cards virtual_cards check_issue])
    end

    context 'for an unqualified account' do
      it 'doesnt activate the feature' do
        ft = unqualifiable_account.reload.bank_features.find_by(name: 'wires')
        ft.update(activated_at: nil)
        described_class.new(account: unqualifiable_account, feature: :wires)
          .process
        expect(ft.reload.activated_at).to eq nil
      end
    end

    context 'for an bank that doesnt have the feature' do
      it 'doesnt activate the feature' do
        unqualifiable_account.bank_features.map(&:disable!)
        bank.update(wires: false)
        described_class.new(account: unqualifiable_account, feature: :wires)
          .process
        expect(unqualifiable_account.reload.bank_features.active.count).to eq 0
      end
    end

    context 'for a qualified bank and account' do
      it 'doesnt activate the feature' do
        unqualifiable_account.bank_features.map(&:disable!)
        expect(qualifiable_account.bank_features.active).to be_empty
        ft = qualifiable_account.reload.bank_features.find_by(name: 'wires')
        described_class.new(account: qualifiable_account, feature: :wires)
          .process
        expect(ft.reload.activated_at).to_not eq nil
      end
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
