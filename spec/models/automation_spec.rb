# == Schema Information
#
# Table name: automations
#
#  id                          :bigint           not null, primary key
#  activated_at                :datetime
#  amount_in_cents             :integer
#  cached_schedule             :jsonb
#  day_one                     :integer          not null
#  day_two                     :integer
#  deleted_at                  :datetime
#  deleted_by_feature_disabler :boolean          default(FALSE), not null
#  deleter_type                :string
#  disbursement_strategy       :string           default("user_defined"), not null
#  fallback_to_ats             :boolean          default(FALSE), not null
#  frequency                   :string           not null
#  name                        :string
#  source_type                 :string
#  starts_on                   :date
#  type                        :string           default("Paycheck"), not null
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  account_id                  :bigint           not null
#  creator_id                  :bigint           not null
#  deleter_id                  :integer
#  owner_id                    :bigint
#  recurring_item_stream_id    :integer
#  replaced_automation_id      :integer
#  source_id                   :bigint
#
# Indexes
#
#  index_automations_on_account_id                 (account_id)
#  index_automations_on_cached_schedule            (cached_schedule) USING gin
#  index_automations_on_creator_id                 (creator_id)
#  index_automations_on_deleted_at                 (deleted_at)
#  index_automations_on_owner_id                   (owner_id)
#  index_automations_on_recurring_item_stream_id   (recurring_item_stream_id)
#  index_automations_on_replaced_automation_id     (replaced_automation_id)
#  index_automations_on_source_type_and_source_id  (source_type,source_id)
#  index_automations_on_type                       (type)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (owner_id => users.id)
#
require 'rails_helper'

RSpec.describe Automation, type: :model do
  let(:account) { create(:account) }
  let(:team) { account.team }
  let(:user) { team.members.first }
  let(:teammate) { team.members.second }
  let!(:automation) do
    create(
      :automation,
      :with_rules,
      activated_at: nil,
      creator: user,
      account:
    )
  end

  before { Timecop.freeze(Date.new(2025, 1, 2)) }
  after { Timecop.return }

  describe 'after_create' do
  end

  describe 'after_save' do
    context 'activated_at' do
      context 'when not activated' do
        it 'does not populate the cached_schedule' do
          expect(automation.cached_schedule).to be_blank
        end
        it 'does not send a notification to the team' do
          expect { automation.update(name: 'new name') }.not_to(change do
            ActivityEvent.where(
              event: Activity::AutomationPlus::AutomationRuleCreated::EVENT,
              user: teammate
            ).count
          end)
        end
      end

      context 'when activated' do
        it 'populates the cached_schedule' do
          expect do
            automation.update(activated_at: Time.current)
          end
            .to change {
              automation.reload.cached_schedule
            }.from([]).to(automation.historical_and_upcoming_schedule.map(&:to_s))
        end
        it 'sends a notification to the team' do
          expect { automation.update(activated_at: Time.current) }.to change {
            ActivityEvent.where(
              event: Activity::AutomationPlus::AutomationRuleCreated::EVENT,
              user: teammate
            ).count
          }.by(1)
        end
      end
    end
  end

  describe '#overallocated?' do
    let(:bill) do
      create(
        :bill,
        reserve_mode: 'manual',
        account:,
        frequency: 'weekly',
        amount_in_cents: 1500
      )
    end

    context 'lunchlady automation' do
      let!(:automation) do
        create(
          :automation,
          :with_rules,
          frequency: 'monthly',
          amount_in_cents:,
          activated_at: Time.current,
          creator: user,
          account:,
          disbursement_strategy: 'lunchlady',
          disbursements: [
            { target: bill.bill_reserve, amount_in_cents: 500 }
          ]
        )
      end
      context 'when the predicted amount is less than the source amount' do
        let(:amount_in_cents) { 99_99 }

        it 'returns false' do
          expect(automation.overallocated?).to be false
        end
      end

      context 'when the predicted amount is more than the source amount' do
        let(:amount_in_cents) { 9_99 }

        it 'returns true' do
          expect(automation.overallocated?).to be true
        end
      end
    end

    context 'lunchlady automation' do
      let!(:automation) do
        create(
          :automation,
          :with_rules,
          frequency: 'monthly',
          amount_in_cents:,
          activated_at: Time.current,
          creator: user,
          account:,
          disbursement_strategy: 'user_defined',
          disbursements: [
            { target: bill.bill_reserve, amount_in_cents: 500 }
          ]
        )
      end
      context 'when the predicted amount is less than the source amount' do
        let(:amount_in_cents) { 500 }

        it 'returns false' do
          expect(automation.overallocated?).to be false
        end
      end

      context 'when the predicted amount is more than the source amount' do
        let(:amount_in_cents) { 499 }

        it 'returns true' do
          expect(automation.overallocated?).to be true
        end
      end
    end
  end
end
