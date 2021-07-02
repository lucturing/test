# == Schema Information
#
# Table name: cards
#
#  id                   :bigint           not null, primary key
#  activated_at         :datetime
#  bank_client          :string           default("miser"), not null
#  demo                 :boolean          default(FALSE), not null
#  first_transaction_at :datetime
#  fulfillment_status   :string
#  last_four            :string           not null
#  last_transaction_at  :datetime
#  pin_is_set           :boolean          default(FALSE), not null
#  shipped_on           :date
#  status               :string           default("unactivated"), not null
#  terminated_at        :datetime
#  termination_reason   :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :integer          not null
#  card_product_id      :integer
#  tp_id                :string           not null
#  user_id              :integer          not null
#
# Indexes
#
#  index_cards_on_account_id           (account_id)
#  index_cards_on_activated_at         (activated_at)
#  index_cards_on_card_product_id      (card_product_id)
#  index_cards_on_demo                 (demo)
#  index_cards_on_last_transaction_at  (last_transaction_at)
#  index_cards_on_status               (status)
#  index_cards_on_tp_id                (tp_id) UNIQUE
#  index_cards_on_user_id              (user_id)
#

require 'rails_helper'

RSpec.describe Card, type: :model do
<<<<<<< HEAD
  let!(:card) { create(:card) }

  describe '#generate_limit_restriction' do
    let!(:c) { build(:card) }
    it 'is called on create' do
      expect(c).to receive(:generate_limit_restriction)
      c.save
    end
  end

  describe '#activate!' do
    it 'updates the card status to active' do
      expect { card.activate! }.to change(card, :status).to 'active'
    end

    it 'creates an activity event' do
      expect(ActivityEvent).to receive(:create).with(
        user: card.account.users.first,
        event: 'card_activated',
        meta: { id: card.id }
      )
      card.activate!
    end
  end

  describe '#unfreeze!' do
    it 'updates the card status to active' do
      expect { card.unfreeze! }.to change(card, :status).to 'active'
    end

    it 'creates an activity event' do
      expect(ActivityEvent).to receive(:create).with(
        user: card.account.users.first,
        event: 'card_unfrozen',
        meta: { id: card.id }
      )
      card.unfreeze!
    end
  end

  describe '#freeze!' do
    it 'updates the card status to active' do
      expect { card.freeze! }.to change(card, :status).to 'frozen'
    end

    it 'creates an activity event' do
      expect(ActivityEvent).to receive(:create).with(
        user: card.account.users.first,
        event: 'card_frozen',
        meta: { id: card.id }
      )
      card.freeze!
    end
  end

  describe '#replace!' do
    it 'updates the card status to lost' do
      expect { card.replace!(reason: 'lost') }.to change(
        card,
        :status
      ).to 'lost'
    end

    it 'updates the card status to stolen' do
      expect { card.replace!(reason: 'stolen') }.to change(
        card,
        :status
      ).to 'stolen'
    end

    it 'updates the card status to damaged' do
      expect { card.replace!(reason: 'damaged') }.to change(
        card,
        :status
      ).to 'damaged'
    end

    it 'creates an activity event for lost if lost' do
      expect(ActivityEvent).to receive(:create).with(
        user: card.account.users.first,
        event: 'card_lost',
        meta: { id: card.id }
      )
      card.replace!(reason: 'lost')
    end

    it 'creates an activity event for stolen if stolen' do
      expect(ActivityEvent).to receive(:create).with(
        user: card.account.users.first,
        event: 'card_stolen',
        meta: { id: card.id }
      )
      card.replace!(reason: 'stolen')
    end

    it 'creates an activity event for damaged if damaged' do
      expect(ActivityEvent).to receive(:create).with(
        user: card.account.users.first,
        event: 'card_damaged',
        meta: { id: card.id }
      )
      card.replace!(reason: 'damaged')
=======
  let(:card) { create(:card) }

  describe '#estimated_arrives_on' do
    it 'returns the correct estimate if it hasnt shipped yet' do
      expect(card.estimated_arrives_on).to eq 10.days.from_now.to_date
    end

    it 'returns the correct estimate if it has shipped' do
      card.shipped_on = Date.today
      expect(card.estimated_arrives_on).to eq 7.days.from_now.to_date
>>>>>>> 572f0011719072d7020586153f1a53a2b2f9bbf9
    end
  end
end
