require 'rails_helper'

RSpec.describe FboMigration::Migrators::Rules do
  # let(:user) { create :user, :with_partner }
  # let!(:miser_account) do
  #   create :account,
  #          :miser,
  #          owners: [user, user.onboarding_partner],
  #          migrated_to: fbo_account
  # end
  # let!(:fbo_account) { create :account, owners: [user, user.onboarding_partner] }
  # let(:categories) { user.relationships.first.categories }
  # subject { described_class.new(user: user, from_account: miser_account) }
  # describe '#process' do
  #   let!(:rules) do
  #     create_list :rule,
  #                 2,
  #                 account_ids: [miser_account.id],
  #                 effect: {
  #                   category_id: categories.first.id
  #                 }
  #   end
  #   it 'can be run idempotently' do
  #     expect { subject.process }.to change { Rule.count }.by(2)
  #     expect {
  #       subject.process
  #       subject.process
  #       subject.process
  #       subject.process
  #     }.to_not change { Rule.count }
  #   end
  #   context 'category effect' do
  #     let!(:rules) do
  #       create_list :rule,
  #                   3,
  #                   account_ids: [miser_account.id],
  #                   effect: {
  #                     category_id: categories.first.id
  #                   }
  #     end
  #     it 'copies over rules to new account' do
  #       expect { subject.process }.to(
  #         change { fbo_account.reload.rules.count }.from(0).to(3)
  #       )
  #     end
  #     it 'points new rules to the same ol categories' do
  #       subject.process
  #       expect(
  #         fbo_account.reload.rules.pluck(
  #           :account_ids,
  #           :effect,
  #           :name_criteria,
  #           :name_match_type,
  #           :rule_type,
  #           :source_type,
  #           :creator_id,
  #           :source_id
  #         )
  #       ).to contain_exactly(
  #         [
  #           [fbo_account.id.to_s],
  #           rules.first.effect,
  #           rules.first.name_criteria,
  #           rules.first.name_match_type,
  #           rules.first.rule_type,
  #           rules.first.source_type,
  #           rules.first.creator_id,
  #           rules.first.source_id
  #         ],
  #         [
  #           [fbo_account.id.to_s],
  #           rules.second.effect,
  #           rules.second.name_criteria,
  #           rules.second.name_match_type,
  #           rules.second.rule_type,
  #           rules.second.source_type,
  #           rules.second.creator_id,
  #           rules.second.source_id
  #         ],
  #         [
  #           [fbo_account.id.to_s],
  #           rules.third.effect,
  #           rules.third.name_criteria,
  #           rules.third.name_match_type,
  #           rules.third.rule_type,
  #           rules.third.source_type,
  #           rules.third.creator_id,
  #           rules.third.source_id
  #         ]
  #       )
  #     end
  #     it 'has no errors' do
  #       subject.process
  #       expect(subject.errors).to eq []
  #     end
  #   end
  #   context 'bill or goal effect' do
  #     let!(:bill) do
  #       create :bill,
  #              account: miser_account,
  #              migrated_to: create(:bill, account: fbo_account)
  #     end
  #     let!(:goal) do
  #       create :goal,
  #              account: miser_account,
  #              migrated_to: create(:goal, account: fbo_account)
  #     end
  #     let!(:rules) do
  #       [
  #         create(
  #           :rule,
  #           account_ids: [miser_account.id],
  #           rule_type: 'spend_from_bill',
  #           effect: {
  #             bill_id: bill.id
  #           }
  #         ),
  #         create(
  #           :rule,
  #           account_ids: [miser_account.id],
  #           rule_type: 'spend_from_goal',
  #           effect: {
  #             goal_id: goal.id
  #           }
  #         ),
  #         create(
  #           :rule,
  #           account_ids: [miser_account.id],
  #           rule_type: 'spend_from_goal',
  #           effect: {
  #             goal_id: goal.id + 10
  #           }
  #         )
  #       ]
  #     end
  #     it 'copies over valid rules to new account' do
  #       expect { subject.process }.to(
  #         change { fbo_account.reload.rules.count }.from(0).to(2)
  #       )
  #     end
  #     it 'points new rules to the migrated entities' do
  #       subject.process
  #       expect(
  #         fbo_account.reload.rules.pluck(
  #           :account_ids,
  #           :effect,
  #           :name_criteria,
  #           :name_match_type,
  #           :rule_type,
  #           :source_type,
  #           :creator_id,
  #           :source_id
  #         )
  #       ).to contain_exactly(
  #         [
  #           [fbo_account.id.to_s],
  #           { 'bill_id' => bill.migrated_to.id },
  #           rules.first.name_criteria,
  #           rules.first.name_match_type,
  #           rules.first.rule_type,
  #           rules.first.source_type,
  #           rules.first.creator_id,
  #           rules.first.source_id
  #         ],
  #         [
  #           [fbo_account.id.to_s],
  #           { 'goal_id' => goal.migrated_to.id },
  #           rules.second.name_criteria,
  #           rules.second.name_match_type,
  #           rules.second.rule_type,
  #           rules.second.source_type,
  #           rules.second.creator_id,
  #           rules.second.source_id
  #         ]
  #       )
  #     end
  #     it 'does not put old broken rules in errors' do
  #       subject.process
  #       expect(subject.errors).to eq []
  #     end
  #   end
  # end
end
