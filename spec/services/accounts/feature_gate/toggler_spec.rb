require 'rails_helper'

RSpec.describe Accounts::FeatureGate::Toggler do
  let(:default_bank_features) { %w[billpay_ach check_issue wires] }

  let(:account) do
    create(:account, enabled_bank_features: default_bank_features)
  end

  let(:feature) { 'mrdc' }
  let(:subject) { described_class.new(account: account, feature: feature) }

  let(:process) { subject.process }

  describe '#process' do
    let(:mutex) do
      RedisMutex.new("Accounts::FeatureGate::Toggler.#{account.id}")
    end

    it 'appends the feature' do
      expect { subject.process }.to(
        change { account.enabled_bank_features }
          .from(%w[billpay_ach check_issue wires])
          .to(%w[billpay_ach check_issue wires mrdc])
      )
    end

    it 'removes the feature' do
      account.update(enabled_bank_features: default_bank_features.push(feature))
      expect { subject.process }.to(
        change { account.enabled_bank_features }
          .from(%w[billpay_ach check_issue wires mrdc])
          .to(%w[billpay_ach check_issue wires])
      )
    end

    it 'does nothing if there is already a lock on modifying the account' do
      mutex.lock
      expect { subject.process }.to_not change(account, :enabled_bank_features)
      expect(subject.errors).to eq(
        [{ field: 'account_features', error: 'cannot be updated at this time' }]
      )
      mutex.unlock
    end
  end
end
