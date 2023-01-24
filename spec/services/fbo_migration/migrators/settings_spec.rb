require 'rails_helper'

RSpec.describe FboMigration::Migrators::Settings do
  # let_it_be(:user) { create :user, :with_partner }
  # let_it_be(:fbo_account) { create :account, owners: [user] }
  # let_it_be(:miser_account) do
  #   create :account, :miser, owners: [user], migrated_to: fbo_account
  # end
  # let_it_be(:goals) do
  #   create_list(:goal, 2, creator: user, account: miser_account)
  # end
  # let_it_be(:bills) do
  #   create_list(:bill, 2, creator: user, account: miser_account)
  # end
  # let_it_be(:rule) do
  #   create(
  #     :rule,
  #     account_ids: [miser_account.id],
  #     rule_type: 'spend_from_goal',
  #     effect: {
  #       goal_id: goals.first.id
  #     }
  #   )
  # end
  # subject { described_class.new(user: user, from_account: miser_account) }
  # describe '#process' do
  #   let(:original_ids) { [miser_account.id.to_s] }
  #   let(:new_ids) { [miser_account.id.to_s, fbo_account.id.to_s] }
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
  #         status: 'card_activated'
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
  #     context 'when partner has migrated their settings already' do
  #       before do
  #         described_class.new(user: user.onboarding_partner, from_account: miser_account)
  #           .process
  #       end
  #       it 'does not attempt to re-migrate shared bills, goals, or rules',
  #          :aggregate_failures do
  #         expect { subject.process }.to_not(
  #           change do
  #             [
  #               Bill.count,
  #               Goal.count,
  #               bills.map { |bill| bill.reload.migrated_to },
  #               goals.map { |goal| goal.reload.migrated_to },
  #               rule.migrated_to
  #             ]
  #           end
  #         )
  #         expect(subject.errors).to be_blank
  #       end
  #       it 'updates the users status accurately' do
  #         expect { subject.process }.to(
  #           change { migration.reload.status }
  #             .from('card_activated')
  #             .to('settings_completed')
  #         )
  #       end
  #       it 'does not change partner status' do
  #         expect { subject.process }.to_not(
  #           change { partner_migration.reload.status }
  #         )
  #       end
  #     end
  #     it 'migrates all goals' do
  #       expect { expect(subject.process).to be true }.to change {
  #         goals.map { |goal| goal.reload.migrated_to }
  #       }
  #     end
  #     it 'migrates all bills' do
  #       expect { expect(subject.process).to be true }.to change {
  #         bills.map { |bill| bill.reload.migrated_to }
  #       }
  #     end
  #     it 'migrates all rules' do
  #       expect { subject.process }.to(
  #         change { Rule.where('account_ids @> ?', "{#{fbo_account.id}}").count }
  #           .from(0)
  #           .to(1)
  #       )
  #     end
  #   end
  # end
end
