require 'rails_helper'

RSpec.describe Accounts::EnvironmentSetup do
  let!(:account) { create(:account, skip_environment_setup: true) }
  before do
    account
      .account_application
      .users
      .map do |owner|
        Accounts::OwnerAssigner.new(
          account: account,
          user: owner,
          async_owner_sync: true
        ).process
      end
  end

  subject { described_class.new(account: account) }

  before do
    account.skip_environment_setup = false # disable it to let setup go through
  end

  describe '#process', :include_vault_client do
    it 'sets up an internal counterparty for the account' do
      expect { subject.process }.to change {
          account.reload.internal_counterparty
        }
        .from(nil)
        .to(a_kind_of(Counterparty))
    end

    it 'sets up bank-level features' do
      account.bank_features.destroy_all
      expect(account.bank_features).to be_empty
      subject.process
      expect(account.reload.bank_features).to_not be_empty
    end

    it 'sets up limit restrictions' do
      lu = Limits::Upserter.new(limited_object: account)
      expect(lu).to receive(:process)
      expect(Limits::Upserter).to receive(:new).with(
        limited_object: account
      ).and_return lu
      subject.process
    end

    it 'sets the environment_setup_at timestamp if nil' do
      account.update(environment_setup_at: nil)
      Timecop.freeze(Time.current.beginning_of_minute) do
        expect { subject.process }.to change { account.environment_setup_at }
          .from(nil)
          .to(Time.current)
      end
    end

    context 'product testing' do
      let!(:active_product_test) do
        create :product_test, :active, scope: 'account'
      end

      let!(:inactive_product_test) do
        create :product_test, :expired, scope: 'account'
      end

      it 'adds the account to active account-level product tests' do
        subject.process
        expect(account.product_tests).to contain_exactly active_product_test
      end
    end

    context 'individual account' do
      let!(:account) { create(:account, :individual) }
      let(:user) { account.users.first }
      it 'sets zeta_pay_eligible to true' do
        expect { subject.process }.to change {
            account.reload.zeta_pay_eligible
          }
          .from(false)
          .to(true)
      end

      it 'generates a zeta_tag for the user' do
        expect { subject.process }.to change { user.zeta_tags.active }
          .from(nil)
          .to(
            an_object_having_attributes(
              name: user.name.parameterize,
              deleted_at: nil
            )
          )
      end
    end

    context 'joint account' do
      let!(:account) { create(:account, :joint) }
      it 'does not set zeta_pay_eligible to true' do
        expect { subject.process }.to_not(
          change { account.reload.zeta_pay_eligible }.from(false)
        )
      end
    end
  end
end
