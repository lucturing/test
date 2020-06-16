# == Schema Information
#
# Table name: goals
#
#  id                     :bigint           not null, primary key
#  archived_at            :datetime
#  auto_amount_in_cents   :integer          default(0), not null
#  auto_day_one           :integer
#  auto_day_two           :integer
#  auto_frequency         :string
#  auto_month_one         :integer
#  auto_month_two         :integer
#  auto_source_type       :string
#  auto_start_date        :date
#  autosave               :boolean          default(FALSE), not null
#  completed_at           :datetime
#  goal_type              :string           not null
#  nickname               :string           not null
#  target_amount_in_cents :integer          not null
#  target_date            :date
#  user_ids               :text             default([]), not null, is an Array
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  archiver_id            :integer
#  auto_source_id         :integer
#  creator_id             :integer          not null
#
# Indexes
#
#  index_goals_on_auto_start_date                             (auto_start_date)
#  index_goals_on_autosave_and_auto_day_one_and_auto_day_two  (autosave,auto_day_one,auto_day_two)
#  index_goals_on_completed_at                                (completed_at)
#  index_goals_on_target_date                                 (target_date)
#  index_goals_on_user_ids                                    (user_ids) USING gin
#

require 'rails_helper'

RSpec.describe Goal, type: :model do
  let(:user) { create(:user) }
  let(:partner) { create(:user) }
  let(:goal) { create(:goal, creator: user, user_ids: [user.id, partner.id]) }

  describe '#balance_in_cents' do
    context 'with no ledger items' do
      it 'returns a balance of 0' do
        expect(goal.balance_in_cents).to eq 0
      end
    end

    context 'with ledger items' do
      let!(:item) do
        create(
          :goal_ledger_item,
          credit_amount_in_cents: 550,
          ending_balance_in_cents: 550,
          goal: goal,
          source: create(:tran)
        )
      end

      it 'returns the expected balance' do
        expect(goal.balance_in_cents).to eq 550
      end
    end
  end

  describe '#archive!' do
    it 'expects an argument for who archived it' do
      expect { goal.archive! }.to raise_error ArgumentError
    end

    it 'updates the expected fields to archive' do
      expect(goal.archiver).to eq nil
      expect(goal.archived_at).to eq nil
      goal.archive!(by: user)
      expect(goal.archiver).to eq user
      expect(goal.archived_at).to_not eq nil
    end
  end

  describe '#can_transfer_to?' do
    it 'returns true if the goal belongs to the same users' do
      goal2 = create(:goal, creator: user, user_ids: [user.id, partner.id])
      expect(goal.can_transfer_to?(goal2)).to eq true
    end

    it 'returns false if the goal doesnt belong to the same users' do
      goal2 = create(:goal, creator: user, user_ids: [partner.id])
      expect(goal.can_transfer_to?(goal2)).to eq false
    end
  end

  describe '#completed?' do
    it 'returns true if the completed_at timestamp is present' do
      goal.completed_at = Time.now.utc
      expect(goal.completed?).to eq true
    end

    it 'returns false if the completed_at timestamp is nil' do
      expect(goal.completed_at).to eq nil
      expect(goal.completed?).to eq false
    end
  end

  describe '#mark_complete' do
    it 'updates the completed timestamp' do
      expect(goal.completed_at).to eq nil
      goal.mark_complete
      expect(goal.completed_at).to_not eq nil
    end
  end

  describe '#mark_incomplete' do
    it 'updates the completed timestamp' do
      goal.mark_complete
      expect(goal.completed_at).to_not eq nil
      goal.mark_incomplete
      expect(goal.completed_at).to eq nil
    end
  end

  describe '#notify_owners_of_target_reached' do
    context 'with an underfunded goal' do
      it 'returns false without creating an activity event' do
        expect(goal.funded_perc < 100).to eq true
        expect { goal.notify_owners_of_target_reached }.to_not change(
                        ActivityEvent,
                        :count
                      )
      end
    end

    context 'with a funded goal' do
      before { allow(goal).to receive(:funded_perc).and_return 100 }

      it 'creates activity events with the expected arguments for the owners' do
        expect(ActivityEvent).to receive(:create).with(
          user_id: user.id,
          event: Activity::Goals::TargetReached::EVENT,
          meta: { id: goal.id }
        )
        expect(ActivityEvent).to receive(:create).with(
          user_id: partner.id,
          event: Activity::Goals::TargetReached::EVENT,
          meta: { id: goal.id }
        )
        goal.notify_owners_of_target_reached
      end
    end
  end

  describe '#funded_perc' do
    it 'returns 100 if the target amount is 0' do
      goal.target_amount_in_cents = 0
      expect(goal.funded_perc).to eq 100
    end

    it 'returns 50 if the balance is half fulfilled' do
      expect(goal).to receive(:balance_in_cents).and_return (
                                              goal.target_amount_in_cents / 2
                                            )
      expect(goal.funded_perc).to eq 50
    end

    it 'returns the expected integer for odd-number percentages' do
      goal.target_amount_in_cents = 13
      expect(goal).to receive(:balance_in_cents).and_return 7
      expect(goal.funded_perc).to eq 53
    end
  end
end
