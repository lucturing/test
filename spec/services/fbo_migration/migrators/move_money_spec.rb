require 'rails_helper'

RSpec.describe FboMigration::Migrators::MoveMoney do
  # let_it_be(:user) { create :user, :with_partner }
  # let_it_be(:fbo_account) { create :account, owners: [user, user.onboarding_partner] }
  # let_it_be(:miser_account) do
  #   create :account,
  #          :miser,
  #          owners: [user, user.onboarding_partner],
  #          migrated_to: fbo_account,
  #          team: create(:team)
  # end
  # let_it_be(:migration) do
  #   user.create_fbo_pending_migration!(
  #     ssn_last_4: '4321',
  #     ssn_token: 'tkn_4321',
  #     account: miser_account,
  #     status: 'move_money_started'
  #   )
  # end
  # let_it_be(:partner_migration) do
  #   user.onboarding_partner.create_fbo_pending_migration!(
  #     ssn_last_4: '1234',
  #     ssn_token: 'tkn_1234',
  #     account: miser_account,
  #     status: 'partner_funding_completed'
  #   )
  # end
  # let!(:old_bills) { create_list :bill, 3, account: miser_account }
  # let!(:new_bills) do
  #   old_bills.map { |ob| create :bill, account: fbo_account, migrated_from: ob }
  # end
  # let!(:old_goals) do
  #   [
  #     create(
  #       :goal,
  #       account: miser_account,
  #       nickname: 'Cat Food',
  #       creator: user
  #     ),
  #     create(
  #       :goal,
  #       account: miser_account,
  #       nickname: 'Bat Food',
  #       creator: user
  #     ),
  #     create(
  #       :goal,
  #       account: miser_account,
  #       nickname: 'Gnat Food',
  #       creator: user
  #     )
  #   ].tap do |goals|
  #     goals.each_with_index do |g, i|
  #       create(
  #         :ledger_item,
  #         subaccount_id: g.id,
  #         ending_balance_in_cents: 100_00 * i
  #       )
  #     end
  #   end
  # end
  # let!(:new_goals) do
  #   [
  #     create(:goal, account: fbo_account, nickname: 'Cat Food', creator: user),
  #     create(:goal, account: fbo_account, nickname: 'Bat Food', creator: user),
  #     create(:goal, account: fbo_account, nickname: 'Gnat Food', creator: user)
  #   ]
  # end
  # before do
  #   old_goals.each_with_index do |og, i|
  #     og.complete_migration_to!(to: new_goals[i])
  #   end
  #   old_bills.each_with_index do |ob, i|
  #     ob.complete_migration_to!(to: new_bills[i])
  #   end
  # end
  # subject do
  #   described_class.new(
  #     user: user,
  #     from_account: miser_account,
  #     to_account: fbo_account
  #   )
  # end
  # describe '#process' do
  #   let(:funding_calculator) do
  #     instance_double(
  #       'FboMigration::FundsTransferCalculator',
  #       total_to_transfer: 1_234_567
  #     )
  #   end
  #   context 'when partner has moved their money already' do
  #     let(:partner_migrator) do
  #       described_class.new(user: user.onboarding_partner, from_account: miser_account)
  #     end
  #     before { partner_migrator.process }
  #     it 'does not schedule another transfer' do
  #       expect { subject.process }.to_not change { Transfer.book.count }
  #     end
  #     it 'updates the users status accurately' do
  #       expect { subject.process }.to(
  #         change { migration.reload.status }
  #           .from('move_money_started')
  #           .to('move_money_completed')
  #       )
  #     end
  #     it 'does not change partner status' do
  #       expect { subject.process }.to_not(
  #         change { partner_migration.reload.status }
  #       )
  #     end
  #   end
  #   before do
  #     allow(FboMigration::FundsTransferCalculator).to receive(:for)
  #       .with(miser_account)
  #       .and_return(funding_calculator)
  #   end
  #   it 'closes out goals' do
  #     # Old goals where balance > $0
  #     expect { subject.process }.to change { Transfer.zeta_book.count }.by(2)
  #   end
  #   it 'moves the correct amount of money to the new account',
  #      :aggregate_failures do
  #     expect { subject.process }.to change { Transfer.zeta_ach.count }.by(1)
  #     expect(ErrorLog.all).to be_blank
  #     expect(Transfer.zeta_ach.last).to have_attributes(
  #       to: fbo_account,
  #       from: miser_account,
  #       amount_in_cents: 1_234_567,
  #       creator: user
  #     )
  #   end
  #   it 'records the correct status for user' do
  #     expect { subject.process }.to(
  #       change { user.fbo_pending_migration.status }
  #         .from('move_money_started')
  #         .to('move_money_completed')
  #     )
  #   end
  #   it 'records the funding transfer started for both users' do
  #     expect { subject.process }.to(
  #       change { fbo_account.reload.funding_transfer_id }
  #         .from(nil)
  #         .to(a_kind_of(Integer))
  #     )
  #   end
  #   it 'sets the old team to limited' do
  #     expect { subject.process }.to change {
  #         miser_account.team.feature_limited
  #       }
  #       .from(false)
  #       .to(true)
  #   end
  #   it 'changes the old team name to "Old Account"' do
  #     expect { subject.process }.to change { miser_account.team.name }.to(
  #       'Old Account'
  #     )
  #   end
  #   it 'archives any goals that have been migrated to the new account' do
  #     expect { subject.process }.to(
  #       change { old_goals.map { |g| g.reload.active? } }
  #         .from([true, true, true])
  #         .to([false, false, false])
  #     )
  #   end
  #   it 'archives any bills that have been migrated to the new account' do
  #     expect { subject.process }.to(
  #       change { old_bills.map { |b| b.reload.active? } }
  #         .from([true, true, true])
  #         .to([false, false, false])
  #     )
  #   end
  #   context 'total to transfer is 0' do
  #     let(:funding_calculator) do
  #       instance_double(
  #         'FboMigration::FundsTransferCalculator',
  #         total_to_transfer: 0
  #       )
  #     end
  #     it 'does not make an account-to-account transfer' do
  #       expect { subject.process }.to_not change { Transfer.zeta_ach.count }
  #       expect(ErrorLog.all).to be_blank
  #     end
  #     it 'updates the users status accurately' do
  #       expect { subject.process }.to(
  #         change { migration.reload.status }
  #           .from('move_money_started')
  #           .to('move_money_completed')
  #       )
  #     end
  #   end
  #   context 'transfer errors' do
  #     let_it_be(:fbo_account) { create :account }
  #     it 'records the error', :aggregate_failures do
  #       expect { subject.process }.to_not change { Transfer.zeta_ach.count }
  #       expect(ErrorLog.last).to have_attributes(
  #         location: "#{described_class.name}#process",
  #         message:
  #           'Unable to schedule transfer for $12,345.67. [{:field=>"to_id", :error=>"could not be found"}]',
  #         data: {
  #           user_id: user.id,
  #           from_account_id: miser_account.id,
  #           to_account_id: fbo_account.id
  #         }.stringify_keys,
  #         source: miser_account
  #       )
  #     end
  #     it 'records the correct status for both users FBO migration records' do
  #       expect { subject.process }.to(
  #         change do
  #             [
  #               user.fbo_pending_migration.reload.status,
  #               user.onboarding_partner.fbo_pending_migration.reload.status
  #             ]
  #           end
  #           .from(%w[move_money_started partner_funding_completed])
  #           .to(%w[move_money_error move_money_error])
  #       )
  #     end
  #     it 'does not change funding transfer fields' do
  #       expect { subject.process }.to_not(
  #         change { fbo_account.reload.funding_transfer_id }.from(nil)
  #       )
  #     end
  #   end
  # end
end
