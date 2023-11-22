# == Schema Information
#
# Table name: subaccounts
#
#  id                           :bigint           not null, primary key
#  archived_at                  :datetime
#  autosave_after_completed     :boolean          default(FALSE)
#  balance_in_cents             :integer          default(0)
#  balance_in_cents_at_close    :integer
#  completed_at                 :datetime
#  emoji                        :string
#  funded_full_at               :datetime
#  funded_half_at               :datetime
#  funded_quarter_at            :datetime
#  funded_three_quarters_at     :datetime
#  nickname                     :string           not null
#  purpose                      :string           not null
#  skip_milestone_notifications :boolean          default(FALSE)
#  soft_archived_at             :datetime
#  target_amount_in_cents       :integer
#  target_date                  :date
#  type                         :string
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#  account_id                   :integer          not null
#  archiver_id                  :integer
#  bill_id                      :bigint
#  creator_id                   :integer          not null
#
# Indexes
#
#  index_subaccounts_on_account_id        (account_id)
#  index_subaccounts_on_archived_at       (archived_at)
#  index_subaccounts_on_bill_id           (bill_id)
#  index_subaccounts_on_completed_at      (completed_at)
#  index_subaccounts_on_soft_archived_at  (soft_archived_at)
#  index_subaccounts_on_target_date       (target_date)
#

require 'rails_helper'

RSpec.describe Goal, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let(:goal) { create(:goal, account: account, creator: user) }

  describe 'after_save' do
    let(:message_handler) { double :message_handler, handle: true }
    let!(:subscriber) do
      Notifications::Event.subscribe(
        Notifications::Event::FUNDING_OPTIONS_UPDATED
      ) { |payload| message_handler.handle(payload) }
    end
    after { Notifications::Event.unsubscribe(subscriber) }

    it 'instruments a FUNDING_OPTIONS_UPDATED event' do
      expect(message_handler).to receive(:handle).with(
        OpenStruct.new(account_id: account.id, user_id: user.id, async?: true)
      )
      expect(message_handler).to receive(:handle).with(
        OpenStruct.new(
          account_id: account.id,
          user_id: partner.id,
          async?: true
        )
      )

      goal.update!(nickname: 'New name')
    end

    it 'updates team feature adoption level' do
      expect { goal.save }.to(
        change { account.team.reload.feature_adoption_level }
      )
    end

    it 'sets "has_has_goal" to true on parent account' do
      expect { expect(goal.save).to be true }.to change {
          account.reload.has_had_goal?
        }
        .from(false)
        .to(true)
    end
  end

  describe '#balance_in_cents' do
    context 'with no ledger items' do
      it 'returns a balance of 0' do
        expect(goal.balance_in_cents).to eq 0
      end
    end

    context 'with ledger items' do
      let!(:item) do
        create(
          :ledger_item,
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

  describe '#can_zeta_book_transfer_to?' do
    it 'returns true if the goal belongs to the same users' do
      goal2 = create(:goal, account: account, creator: user)
      expect(goal.can_zeta_book_transfer_to?(goal2)).to eq true
    end

    it 'returns true if the goal belongs to the same users in a different order' do
      goal2 = create(:goal, account: account, creator: partner)
      expect(goal.can_zeta_book_transfer_to?(goal2)).to eq true
    end

    it 'returns false if the goal doesnt belong to the same account' do
      goal2 = create(:goal, account: create(:account), creator: user)
      expect(goal.can_zeta_book_transfer_to?(goal2)).to eq false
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
        expect { goal.notify_owners_of_target_reached }.to change(
          ActivityEvent,
          :count
        ).by(2)
        evts = ActivityEvent.where(event: Activity::Goals::TargetReached::EVENT)
        expect(evts.pluck(:user_id)).to match_array [user.id, partner.id]
        expect(evts.pluck(:meta).uniq).to eq([{ 'id' => goal.id }])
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
