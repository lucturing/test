# == Schema Information
#
# Table name: paychecks
#
#  id                       :bigint           not null, primary key
#  activated_at             :datetime
#  amount_in_cents          :integer
#  day_one                  :integer          not null
#  day_two                  :integer
#  deleted_at               :datetime
#  deleter_type             :string
#  frequency                :string           not null
#  name                     :string
#  starts_on                :date
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :bigint           not null
#  creator_id               :bigint           not null
#  deleter_id               :integer
#  owner_id                 :bigint
#  recurring_item_stream_id :integer
#
# Indexes
#
#  index_paychecks_on_account_id                (account_id)
#  index_paychecks_on_creator_id                (creator_id)
#  index_paychecks_on_deleted_at                (deleted_at)
#  index_paychecks_on_owner_id                  (owner_id)
#  index_paychecks_on_recurring_item_stream_id  (recurring_item_stream_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (owner_id => users.id)
#
require 'rails_helper'

RSpec.describe Paycheck, type: :model do
  let(:account) { create(:account) }
  let(:team) { account.team }
  let(:user) { team.members.first }
  let(:teammate) { team.members.second }
  let!(:paycheck) do
    create(
      :paycheck,
      :with_rules,
      activated_at: nil,
      creator: user,
      account: account
    )
  end

  describe 'after_save' do
    context 'activated_at' do
      context 'when not activated' do
        it 'does not send a notification to the team' do
          expect { paycheck.update(name: 'new name') }.not_to change {
            ActivityEvent.where(
              event: Activity::AutomationPlus::PaycheckRuleCreated::EVENT,
              user: teammate
            ).count
          }
        end
      end

      context 'when activated' do
        it 'sends a notification to the team' do
          expect { paycheck.update(activated_at: Time.current) }.to change {
            ActivityEvent.where(
              event: Activity::AutomationPlus::PaycheckRuleCreated::EVENT,
              user: teammate
            ).count
          }.by(1)
        end
      end
    end
  end
end
