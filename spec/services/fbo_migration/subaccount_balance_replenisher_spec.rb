require 'rails_helper'

RSpec.describe FboMigration::SubaccountBalanceReplenisher,
               :include_vault_client do
  #   let!(:user) { create :user, :with_partner }
  #   let!(:miser_account) { create :account, :miser, owners: [user, user.partner] }
  #   let(:old_goals) do
  #     [
  #       create(
  #         :goal,
  #         nickname: 'Barn Remodel',
  #         account: miser_account,
  #         archived_at: 2.days.ago,
  #         balance_in_cents_at_close: 200_00
  #       ),
  #       create(
  #         :goal,
  #         nickname: 'I Want a Pony',
  #         account: miser_account,
  #         archived_at: 2.days.ago,
  #         balance_in_cents_at_close: 400_00
  #       ),
  #       create(
  #         :goal,
  #         nickname: 'Ringo Snacks',
  #         account: miser_account,
  #         archived_at: 2.days.ago,
  #         balance_in_cents_at_close: 75_00
  #       ),
  #       create(
  #         :goal,
  #         nickname: 'Bunny Food',
  #         account: miser_account,
  #         archived_at: 2.days.ago,
  #         balance_in_cents_at_close: 50_00
  #       ),
  #       create(
  #         :goal,
  #         nickname: 'Hopes & Dreams',
  #         account: miser_account,
  #         archived_at: 2.years.ago,
  #         balance_in_cents_at_close: 250_00
  #       )
  #     ]
  #   end

  #   let!(:new_goals) do
  #     [
  #       create(
  #         :goal,
  #         nickname: 'Saddle',
  #         account: fbo_account,
  #         migrated_from: nil
  #       ),
  #       create(
  #         :goal,
  #         nickname: 'Barn Remodel',
  #         account: fbo_account,
  #         migrated_from: old_goals.first
  #       ),
  #       create(
  #         :goal,
  #         nickname: 'I Want a Pony',
  #         account: fbo_account,
  #         migrated_from: old_goals.second
  #       ),
  #       create(
  #         :goal,
  #         nickname: 'Ringo Snacks',
  #         account: fbo_account,
  #         migrated_from: old_goals.third
  #       ),
  #       create(
  #         :goal,
  #         nickname: 'Bunny Food',
  #         account: fbo_account,
  #         migrated_from: old_goals.fourth
  #       )
  #     ]
  #   end

  #   let!(:fbo_account) do
  #     create :account,
  #            owners: [user, user.partner],
  #            migrated_from: miser_account,
  #            last_current_balance: (tp_account_balance.to_f * 100).round,
  #            last_available_balance: (tp_account_balance.to_f * 100).round,
  #            last_balance_updates_at: Time.current
  #   end

  #   let(:tp_account_balance) { '1000.00' }

  #   subject { described_class.new(account: fbo_account) }

  #   describe '#completable?' do
  #     context 'service has not been run' do
  #       it 'is true' do
  #         expect(subject.completable?).to be true
  #       end
  #     end

  #     context 'service has been run' do
  #       before do
  #         IdempotencyKey.create(
  #           key: subject.send(:key),
  #           location: described_class.name
  #         )
  #       end

  #       it 'is false' do
  #         expect(subject.completable?).to be false
  #       end
  #     end
  #   end

  #   describe '#all_subaccounts_replenished?' do
  #     context 'account balance is sufficient to replenish all goals' do
  #       it 'is true' do
  #         subject.process
  #         expect(subject.all_subaccounts_replenished?).to be true
  #       end
  #     end

  #     context 'account balance is insufficient to replenish all goals' do
  #       let(:tp_account_balance) { '100.00' }

  #       it 'is false' do
  #         subject.process
  #         expect(subject.all_subaccounts_replenished?).to be false
  #       end
  #     end
  #   end

  #   describe '#unreplenished_subaccounts' do
  #     context 'account balance is sufficient to replenish all goals' do
  #       it 'is empty' do
  #         subject.process
  #         expect(subject.unreplenished_subaccounts).to be_empty
  #       end
  #     end

  #     context 'account balance is insufficient to replenish all goals' do
  #       let(:tp_account_balance) { '425.00' }

  #       it 'includes subaccounts that were not replenished' do
  #         subject.process
  #         expect(subject.unreplenished_subaccounts.map(&:nickname)).to eq(
  #           ['Barn Remodel', 'Ringo Snacks', 'Bunny Food']
  #         )
  #       end
  #     end
  #   end

  #   describe '#process' do
  #     context 'account balance is sufficient to replenish all goals' do
  #       it 'is successful' do
  #         expect(subject.process).to be true
  #       end

  #       it 'creates a book transfer from the account to each goal' do
  #         expect { subject.process }.to(change { Transfer.zeta_book.count }.by(4))
  #       end

  #       it 'does not attempt to replenish new goals' do
  #         subject.process
  #         balances =
  #           new_goals.each_with_object({}) do |g, memo|
  #             memo[g.nickname] = g.balance_in_cents
  #           end

  #         expect(balances).to eq(
  #           'I Want a Pony' => 400_00,
  #           'Barn Remodel' => 200_00,
  #           'Ringo Snacks' => 75_00,
  #           'Bunny Food' => 50_00,
  #           'Saddle' => 0
  #         )
  #       end
  #     end

  #     context 'account balance is not sufficient balance to replenish all goals' do
  #       let(:tp_account_balance) { '650.00' }

  #       it 'creates a book transfer from the account to each goal that can be funded' do
  #         expect { subject.process }.to(change { Transfer.zeta_book.count }.by(2))
  #       end

  #       it 'replenishes goals with highest former balance first' do
  #         subject.process
  #         balances =
  #           new_goals.each_with_object({}) do |g, memo|
  #             memo[g.nickname] = g.balance_in_cents
  #           end

  #         expect(balances).to eq(
  #           'I Want a Pony' => 400_00,
  #           'Barn Remodel' => 200_00,
  #           'Ringo Snacks' => 0,
  #           'Bunny Food' => 0,
  #           'Saddle' => 0
  #         )
  #       end
  #     end

  #     context 'account does not have a migrated_from record' do
  #       let(:old_goals) { [] }
  #       let!(:miser_account) { nil }

  #       it 'does not change subaccount balances' do
  #         expect { subject.process }.to_not(
  #           change { new_goals.map(&:balance_in_cents) }
  #         )
  #       end
  #     end

  #     context 'account does not have subaccounts' do
  #       let(:new_goals) { [] }
  #       it 'does not make transfers' do
  #         expect { subject.process }.to_not(change { Transfer.count })
  #       end
  #     end
  #   end
end
