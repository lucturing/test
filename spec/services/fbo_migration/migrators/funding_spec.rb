require 'rails_helper'

RSpec.describe FboMigration::Migrators::Funding do
  # let_it_be(:user) { create :user, :with_partner }
  # let_it_be(:fbo_account) { create :account, owners: [user] }
  # let_it_be(:miser_account) do
  #   create :account, :miser, owners: [user], migrated_to: fbo_account
  # end
  # let_it_be(:fbo_goal) { create(:goal, creator: user, account: fbo_account) }
  # let_it_be(:miser_goal) do
  #   create(:goal, creator: user, account: miser_account, migrated_to: fbo_goal)
  # end
  # # Counterparties
  # let_it_be(:active_counterparty) do
  #   create :counterparty, creator: user, bank_client: :miser
  # end
  # let_it_be(:partner_counterparty) do
  #   create :counterparty, creator: user.onboarding_partner, bank_client: :miser
  # end
  # let_it_be(:inactive_counterparty) do
  #   create :counterparty,
  #          creator: user,
  #          deleted_at: Time.current,
  #          bank_client: :miser
  # end
  # # Transfers
  # let_it_be(:unprocessed_xfer_today) do
  #   create(
  #     :transfer,
  #     process_on: Date.current,
  #     creator: user,
  #     amount_in_cents: 100,
  #     from: active_counterparty,
  #     to: miser_account,
  #     account: miser_account
  #   )
  # end
  # let_it_be(:unprocessed_xfer_tomorrow) do
  #   create(
  #     :transfer,
  #     process_on: 1.day.from_now,
  #     creator: user,
  #     amount_in_cents: 100,
  #     from: active_counterparty,
  #     to: miser_account,
  #     account: miser_account
  #   )
  # end
  # let_it_be(:unprocessed_xfer_in_2_days) do
  #   create(
  #     :transfer,
  #     process_on: 2.days.from_now,
  #     creator: user,
  #     amount_in_cents: 100,
  #     from: active_counterparty,
  #     to: miser_account,
  #     account: miser_account
  #   )
  # end
  # let_it_be(:unprocessed_partner_xfer_in_2_days) do
  #   create(
  #     :transfer,
  #     process_on: 2.days.from_now,
  #     creator: user.onboarding_partner,
  #     amount_in_cents: 100,
  #     from: active_counterparty,
  #     to: miser_account,
  #     account: miser_account
  #   )
  # end
  # let_it_be(:unprocessed_goal_xfer_in_2_days) do
  #   create(
  #     :transfer,
  #     process_on: 2.days.from_now,
  #     creator: user,
  #     amount_in_cents: 100,
  #     from: active_counterparty,
  #     to: miser_goal,
  #     account: miser_account
  #   )
  # end
  # # Recurring transfers
  # let_it_be(:rt_from_account) do
  #   create(
  #     :recurring_transfer,
  #     frequency: :weekly,
  #     amount_in_cents: 200,
  #     from: miser_account,
  #     to: active_counterparty,
  #     creator: user,
  #     starts_at: 2.weeks.ago,
  #     account: miser_account
  #   )
  # end
  # let_it_be(:rt_from_account_to_goal) do
  #   create(
  #     :recurring_transfer,
  #     frequency: :monthly,
  #     amount_in_cents: 200,
  #     from: miser_account,
  #     to: miser_goal,
  #     creator: user,
  #     starts_at: 20.days.ago
  #   )
  # end
  # let_it_be(:rt_from_goal_to_counterparty) do
  #   create(
  #     :recurring_transfer,
  #     frequency: :weekly,
  #     amount_in_cents: 200,
  #     from: miser_goal,
  #     to: active_counterparty,
  #     creator: user,
  #     starts_at: 2.days.from_now
  #   )
  # end
  # let_it_be(:disbursement_1) do
  #   create(
  #     :disbursement,
  #     source: unprocessed_xfer_in_2_days,
  #     creator: user,
  #     effects: [{ to_id: miser_goal.id, to_type: 'Goal', amount_in_cents: 50 }]
  #   )
  # end
  # let_it_be(:disbursement_1) do
  #   create(
  #     :disbursement,
  #     source: unprocessed_xfer_in_2_days,
  #     creator: user,
  #     effects: [
  #       { to_id: miser_account.id, to_type: 'Account', amount_in_cents: 50 }
  #     ]
  #   )
  # end
  # subject { described_class.new(user: user, from_account: miser_account) }
  # describe '#process', :include_vault_client do
  #   context 'without a completed FBO opt-in' do
  #     it 'fails', :aggregate_failures do
  #       expect(subject.process).to be false
  #       expect(subject.errors.map(&:to_s)).to eq [
  #            FboMigration::Error.new(
  #              "User #{user.id} has not opted-in to FBO migration"
  #            ).to_s
  #          ]
  #     end
  #   end
  #   context 'with a completed FBO opt-in' do
  #     let_it_be(:migration) do
  #       user.create_fbo_pending_migration!(
  #         ssn_last_4: '4321',
  #         ssn_token: 'tkn_4321',
  #         account: miser_account,
  #         status: 'settings_completed'
  #       )
  #     end
  #     let_it_be(:partner_migration) do
  #       user.onboarding_partner.create_fbo_pending_migration!(
  #         ssn_last_4: '1234',
  #         ssn_token: 'tkn_1234',
  #         account: miser_account,
  #         status: 'partner_funding_completed'
  #       )
  #     end
  #     context 'all subaccounts migrated' do
  #       before_all do
  #         miser_goal.complete_migration_to!(to: fbo_goal)
  #         miser_goal.object_migration_to.reload
  #       end
  #       context 'when requested status is partner_funding_started' do
  #         subject do
  #           described_class.new(
  #             user: user,
  #             from_account: miser_account,
  #             status: 'partner_funding_started'
  #           )
  #         end
  #         it 'sets the correct success status' do
  #           expect { subject.process }.to(
  #             change { migration.reload.status }.to('partner_funding_completed')
  #           )
  #         end
  #       end
  #       context 'when partner has migrated their funding already' do
  #         before do
  #           described_class.new(user: user.onboarding_partner, from_account: miser_account)
  #             .process
  #         end
  #         it 'updates the users status accurately' do
  #           expect { subject.process }.to(
  #             change { migration.reload.status }
  #               .from('settings_completed')
  #               .to('funding_completed')
  #           )
  #         end
  #         it 'does not change partner status' do
  #           expect { subject.process }.to_not(
  #             change { partner_migration.reload.status }
  #           )
  #         end
  #       end
  #       it 'moves the users active counterparties' do
  #         active_counterparty.external_keys.fbo.destroy_all
  #         expect { subject.process }.to change {
  #             active_counterparty.external_keys.fbo.length
  #           }
  #           .from(0)
  #           .to(1)
  #       end
  #       it 'does not move the partners active counterparties' do
  #         expect { subject.process }.to_not(
  #           change { partner_counterparty.external_keys.fbo.length }
  #         )
  #       end
  #       it 'cancels old accounts upcoming unprocessed transfers for user',
  #          :aggregate_failures do
  #         expect { subject.process }.to(
  #           change do
  #               [
  #                 unprocessed_xfer_today.reload.status, # unchanging
  #                 unprocessed_xfer_tomorrow.reload.status, # unchanging
  #                 unprocessed_partner_xfer_in_2_days.reload.status, # unchanging
  #                 unprocessed_xfer_in_2_days.reload.status,
  #                 unprocessed_goal_xfer_in_2_days.reload.status
  #               ]
  #             end
  #             .from(%w[hold hold hold hold hold])
  #             .to(%w[hold hold hold canceled canceled])
  #         )
  #       end
  #       it 'migrates transfers correctly', :aggregate_failures do
  #         subject.process
  #         expect(unprocessed_xfer_today.migrated_to).to be_blank
  #         expect(unprocessed_xfer_tomorrow.migrated_to).to be_blank
  #         expect(
  #           unprocessed_xfer_in_2_days.reload.migrated_to
  #         ).to have_attributes(
  #           to: fbo_account,
  #           from: active_counterparty,
  #           account: fbo_account
  #         )
  #         expect(
  #           unprocessed_goal_xfer_in_2_days.reload.migrated_to
  #         ).to have_attributes(
  #           to: fbo_goal,
  #           from: active_counterparty,
  #           account: fbo_account
  #         )
  #         expect(unprocessed_xfer_in_2_days.migrated_to.reload.disbursements)
  #           .to(
  #           contain_exactly(
  #             an_object_having_attributes(
  #               effects: [
  #                 {
  #                   'to_id' => fbo_goal.id,
  #                   'to_type' => 'Goal',
  #                   'amount_in_cents' => 50
  #                 }
  #               ]
  #             ),
  #             an_object_having_attributes(
  #               effects: [
  #                 {
  #                   'to_id' => fbo_account.id,
  #                   'to_type' => 'Account',
  #                   'amount_in_cents' => 50
  #                 }
  #               ]
  #             )
  #           )
  #         )
  #       end
  #       it 'cancels old recurring transfers correctly' do
  #         expect { subject.process }.to(
  #           change do
  #               [
  #                 rt_from_account.reload.active?,
  #                 rt_from_account_to_goal.reload.active?,
  #                 rt_from_goal_to_counterparty.reload.active?
  #               ]
  #             end
  #             .from([true, true, true])
  #             .to([false, false, false])
  #         )
  #       end
  #       it 'migrates recurring transfers correctly', :aggregate_failures do
  #         subject.process
  #         expect(rt_from_account.migrated_to).to have_attributes(
  #           to: active_counterparty,
  #           from: fbo_account,
  #           account: fbo_account
  #         )
  #         expect(rt_from_account_to_goal.migrated_to).to have_attributes(
  #           to: fbo_goal,
  #           from: fbo_account,
  #           account: fbo_account
  #         )
  #         expect(rt_from_goal_to_counterparty.migrated_to).to have_attributes(
  #           to: active_counterparty,
  #           from: fbo_goal,
  #           account: fbo_account
  #         )
  #       end
  #     end
  #   end
  # end
end
