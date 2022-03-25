require 'rails_helper'

RSpec.describe Accounts::EnvironmentSetup do
  let(:account) { create(:account, skip_environment_setup: false) }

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

  describe '#process', :include_vault_client do
    it 'sets up bill info' do
      account.bill_info.destroy
      account.reload
      expect { subject.process }.to change(account, :bill_info).from(nil)
      subject.process
    end

    it 'sets up an internal counterparty for the account' do
      expect { subject.process }.to change { account.internal_counterparty }
        .from(nil)
        .to(a_kind_of(Counterparty))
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

      context 'ProductTest funding_flow_v5.5' do
        let!(:active_product_test) do
          create :product_test,
                 :active,
                 scope: :account,
                 assignment_method: :multivariant,
                 name: ProductTests::Name::FUNDING_FLOW_V5_5
        end

        before do
          allow_any_instance_of(ProductTest).to receive(:variants).and_return(
            [variant]
          )
        end

        context 'is participant in control' do
          let(:variant) { 'control' }

          it 'does not instantly issue physical cards' do
            expect(account).to_not receive(:issue_cards)
            subject.process
          end
        end

        context 'is participant in test_a' do
          let(:variant) { 'test_a' }

          it 'does not instantly issue physical cards' do
            expect(account).to_not receive(:issue_cards)
            subject.process
          end
        end

        context 'is participant in test_b' do
          let(:variant) { 'test_b' }

          it 'instantly issues physical cards' do
            expect(account).to receive(:issue_cards)
            subject.process
          end
        end
      end
    end

    context 'referrals' do
      let!(:active_offer) { create :referral_offer }

      it 'generates referral links for each user' do
        expect { subject.process }.to(
          change do
            account.users.map { |u| u.reload.active_referral_link&.share_url }
          end.from([nil, nil])
        )
      end
    end
  end
end
