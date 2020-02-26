# == Schema Information
#
# Table name: cards
#
#  id                  :bigint           not null, primary key
#  activated_at        :datetime
#  expiry_date         :datetime
#  freeze_info         :jsonb            not null
#  last_transaction_at :datetime
#  number              :string           not null
#  pin_fail_count      :integer          default(0), not null
#  pin_fail_date       :datetime
#  security_code       :integer
#  status              :string           default("pending"), not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  account_id          :integer          not null
#  galileo_id          :integer          not null
#
# Indexes
#
#  index_cards_on_account_id           (account_id)
#  index_cards_on_galileo_id           (galileo_id)
#  index_cards_on_last_transaction_at  (last_transaction_at)
#

require 'rails_helper'

RSpec.describe Card, type: :model do
  let(:card) { create(:card) }

  describe '#activate!' do
    it 'updates the card status to active' do
      expect{ card.activate! }.to change(card, :status).to 'active'
    end

    it 'creates an activity event' do
      expect(ActivityEvent).to receive(:create).with(
        user: card.account.user,
        event: 'card_activated',
        meta: { card_id: card.id }
      )
      card.activate!
    end
  end

  describe '#unfreeze!' do
    it 'updates the card status to active' do
      expect{ card.unfreeze! }.to change(card, :status).to 'active'
    end

    it 'creates an activity event' do
      expect(ActivityEvent).to receive(:create).with(
        user: card.account.user,
        event: 'card_unfrozen',
        meta: { card_id: card.id }
      )
      card.unfreeze!
    end
  end

  describe '#freeze!' do
    it 'updates the card status to active' do
      expect{ card.freeze! }.to change(card, :status).to 'frozen'
    end

    it 'creates an activity event' do
      expect(ActivityEvent).to receive(:create).with(
        user: card.account.user,
        event: 'card_frozen',
        meta: { card_id: card.id }
      )
      card.freeze!
    end
  end

  describe '#replace!' do
    it 'updates the card status to lost' do
      expect{ card.replace!(reason: 'lost') }.to change(card, :status).to 'lost'
    end

    it 'updates the card status to stolen' do
      expect{ card.replace!(reason: 'stolen') }.to change(card, :status).to 'stolen'
    end

    it 'updates the card status to damaged' do
      expect{ card.replace!(reason: 'damaged') }.to change(card, :status).to 'damaged'
    end

    it 'creates an activity event for lost if lost' do
      expect(ActivityEvent).to receive(:create).with(
        user: card.account.user,
        event: 'card_lost',
        meta: { card_id: card.id }
      )
      card.replace!(reason: 'lost')
    end

    it 'creates an activity event for stolen if stolen' do
      expect(ActivityEvent).to receive(:create).with(
        user: card.account.user,
        event: 'card_stolen',
        meta: { card_id: card.id }
      )
      card.replace!(reason: 'stolen')
    end

    it 'creates an activity event for damaged if damaged' do
      expect(ActivityEvent).to receive(:create).with(
        user: card.account.user,
        event: 'card_damaged',
        meta: { card_id: card.id }
      )
      card.replace!(reason: 'damaged')
    end
  end
end
