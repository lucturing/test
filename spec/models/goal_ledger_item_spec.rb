# == Schema Information
#
# Table name: goal_ledger_items
#
#  id                      :bigint           not null, primary key
#  credit_amount_in_cents  :integer          default(0), not null
#  debit_amount_in_cents   :integer          default(0), not null
#  ending_balance_in_cents :integer          not null
#  source_type             :string           not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  goal_id                 :integer          not null
#  source_id               :integer          not null
#
# Indexes
#
#  index_goal_ledger_items_on_goal_id                    (goal_id)
#  index_goal_ledger_items_on_source_id_and_source_type  (source_id,source_type)
#

require 'rails_helper'

RSpec.describe GoalLedgerItem, type: :model do
  let!(:goal) { create :goal }
  let(:user) { goal.users.first }
  let(:partner) { goal.users.last }
  let!(:goal_ledger_item) { create :goal_ledger_item, goal: goal }

  describe '#instrument_save' do
    it 'is called on save' do
      expect(goal_ledger_item).to receive(:instrument_save)
      goal_ledger_item.update!(credit_amount_in_cents: 1000)
    end

    describe 'balance information changes' do
      let(:message_handler) { double(:message_handler, do_stuff_with: nil) }
      let!(:subscriber) do
        Notifications::Event.subscribe(
          Notifications::Event::GOAL_LEDGER_ITEM_SAVED
        ) { |payload| message_handler.do_stuff_with(payload.to_h) }
      end
      after { Notifications::Event.unsubscribe(subscriber) }

      context 'on update' do
        it 'instruments an event for each goal owner' do
          goal_ledger_item.update!(debit_amount_in_cents: 8_675_309)

          expect(message_handler).to have_received(:do_stuff_with).with(
            id: goal_ledger_item.id,
            user_id: user.id.to_s,
            amount_changed?: true
          ).once
          expect(message_handler).to have_received(:do_stuff_with).with(
            id: goal_ledger_item.id,
            user_id: partner.id.to_s,
            amount_changed?: true
          ).once
        end
      end

      context 'on create' do
        let(:goal_ledger_item) { build :goal_ledger_item, goal: goal }

        it 'instruments an event for each goal owner' do
          goal_ledger_item.save!

          expect(message_handler).to have_received(:do_stuff_with).with(
            id: goal_ledger_item.id,
            user_id: user.id.to_s,
            amount_changed?: true
          ).once
          expect(message_handler).to have_received(:do_stuff_with).with(
            id: goal_ledger_item.id,
            user_id: partner.id.to_s,
            amount_changed?: true
          ).once
        end
      end
    end
  end
end
