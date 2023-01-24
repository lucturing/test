# DEPRECATED: Retaining as reference for future account migrations
require 'rails_helper'

RSpec.describe FboMigration::FundsTransferCompletionHandler do
  # let!(:user) { create :user, :with_partner }
  # let!(:miser_account) { create :account, :miser, owners: [user, user.onboarding_partner] }
  # let!(:fbo_account) do
  #   create :account,
  #          owners: [user, user.onboarding_partner],
  #          migrated_from: miser_account,
  #          funding_transfer_completed: funding_transfer_completed
  # end
  # let(:tx) { create(:tran, account: fbo_account, amount_in_cents: 1000) }
  # let!(:funding_transfer) do
  #   create :transfer,
  #          creator: user,
  #          account: miser_account,
  #          to: fbo_account,
  #          from: miser_account,
  #          amount_in_cents: 1000
  # end
  # let(:funding_transfer_completed) { false }
  # before { fbo_account.update!(funding_transfer_id: funding_transfer&.id) }
  # subject { described_class.new(tx: tx) }
  # describe '#process' do
  #   context 'transaction is not a credit' do
  #     let(:tx) { create(:tran, account: fbo_account, amount_in_cents: -1000) }
  #     it 'does not call the subaccount replenisher service' do
  #       expect(FboMigration::SubaccountBalanceReplenisher).to_not receive(:new)
  #       subject.process
  #     end
  #   end
  #   context 'service has already run' do
  #     let(:ikey) do
  #       FboMigration::SubaccountBalanceReplenisher
  #         .new(account: fbo_account)
  #         .send(:ikey)
  #     end
  #     before do
  #       IdempotencyKey.create(
  #         key: ikey,
  #         location: 'FboMigration::SubaccountBalanceReplenisher'
  #       )
  #     end
  #     it 'does not re-alert the user' do
  #       expect { subject.process }.to_not change { Alert.count }
  #     end
  #   end
  #   context 'account has already been funded' do
  #     let(:funding_transfer_completed) { true }
  #     it 'does not call the subaccount replenisher service' do
  #       expect(FboMigration::SubaccountBalanceReplenisher).to_not receive(:new)
  #       subject.process
  #     end
  #   end
  #   context 'account is not migrated from another account' do
  #     before { fbo_account.update(migrated_from: nil) }
  #     it 'does not call the subaccount replenisher service' do
  #       expect(FboMigration::SubaccountBalanceReplenisher).to_not receive(:new)
  #       subject.process
  #     end
  #   end
  #   context 'internal ACH from the old account to this one does not exist' do
  #     let(:funding_transfer) { nil }
  #     let(:funding_transfer_initiated) { false }
  #     it 'does not call the subaccount replenisher service' do
  #       expect(FboMigration::SubaccountBalanceReplenisher).to_not receive(:new)
  #       subject.process
  #     end
  #   end
  #   context 'amount in cents doesnt match up with what we expected' do
  #     let(:tx) { create(:tran, account: fbo_account, amount_in_cents: 2000) }
  #     it 'does not call the subaccount replenisher service' do
  #       expect(FboMigration::SubaccountBalanceReplenisher).to_not receive(:new)
  #       subject.process
  #     end
  #   end
  #   context 'this transaction is everything we dreamed' do
  #     let(:subaccount_replenisher) do
  #       instance_double(
  #         'FboMigration::SubaccountBalanceReplenisher',
  #         process: true,
  #         all_subaccounts_replenished?: all_subaccounts_replenished,
  #         completable?: true
  #       )
  #     end
  #     let(:all_subaccounts_replenished) { true }
  #     it 'calls the subaccount replenisher service' do
  #       expect(FboMigration::SubaccountBalanceReplenisher).to receive(:new)
  #         .with(account: fbo_account)
  #         .and_return(subaccount_replenisher)
  #       subject.process
  #     end
  #     context 'replenisher funded all subaccounts' do
  #       # it 'alerts the user to the outcome' do
  #       #   expect { subject.process }.to(change { Alert.count }.by(2))
  #       # end
  #       it 'marks all account fbo pending migrations as complete' do
  #         expect { subject.process }.to(
  #           change { fbo_account.funding_transfer_completed }
  #             .from(false)
  #             .to(true)
  #         )
  #       end
  #     end
  #     # context 'replenisher did not fund all subaccounts' do
  #     #   let(:all_subaccounts_replenished) { false }
  #     #   before do
  #     #     allow(subaccount_replenisher).to receive(:unreplenished_subaccounts)
  #     #       .and_return([OpenStruct.new(nickname: 'lol')])
  #     #   end
  #     #   it 'alerts the user to the outcome' do
  #     #     expect { subject.process }.to(change { Alert.count }.by(2))
  #     #   end
  #     # end
  #   end
  # end
end
