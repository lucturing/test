# == Schema Information
#
# Table name: cards
#
#  id                        :bigint           not null, primary key
#  activated_at              :datetime
#  admin_frozen              :boolean          default(FALSE), not null
#  admin_frozen_at           :datetime
#  bank_client               :string           default("miser"), not null
#  cards_plus                :boolean          default(FALSE)
#  demo                      :boolean          default(FALSE), not null
#  expiration                :string
#  first_transaction_at      :datetime
#  fulfillment_status        :string
#  last_four                 :string           not null
#  last_transaction_at       :datetime
#  locked_by_account_at      :datetime
#  modality                  :string           default("physical"), not null
#  name                      :string
#  pin_is_set                :boolean          default(FALSE), not null
#  position                  :integer
#  replacement_requested_at  :datetime
#  shipped_on                :date
#  status                    :string           default("unactivated"), not null
#  template                  :string           default("standard"), not null
#  terminate_after_first_use :boolean          default(FALSE), not null
#  terminated_at             :datetime
#  termination_reason        :string
#  update_initial_limit_at   :datetime
#  updated_initial_limit_at  :datetime
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  account_id                :integer          not null
#  card_product_id           :integer
#  companion_id              :integer
#  internal_counterparty_id  :bigint
#  tp_id                     :string           not null
#  user_id                   :integer          not null
#
# Indexes
#
#  index_cards_on_account_id           (account_id)
#  index_cards_on_activated_at         (activated_at)
#  index_cards_on_admin_frozen         (admin_frozen)
#  index_cards_on_card_product_id      (card_product_id)
#  index_cards_on_companion_id         (companion_id)
#  index_cards_on_demo                 (demo)
#  index_cards_on_last_transaction_at  (last_transaction_at)
#  index_cards_on_modality             (modality)
#  index_cards_on_status               (status)
#  index_cards_on_tp_id                (tp_id) UNIQUE
#  index_cards_on_user_id              (user_id)
#  limit_timestamps                    (update_initial_limit_at,updated_initial_limit_at)
#

require 'rails_helper'

RSpec.describe Card, type: :model do
  let(:account) { create(:account) }
  let(:card) do
    create(:card, status: 'unactivated', account: account, bank_client: 'fbo')
  end

  before do
    allow_any_instance_of(Pusher::Client).to receive(:trigger).and_return true
  end

  context 'after_save' do
    include ActiveJob::TestHelper

    it 'syncs limit restrictions when status changes' do
      card.generate_limit_restriction
      card.reload

      expect { card.update!(status: 'activated') }.to have_enqueued_job(
        ::Limits::SyncJob
      ).with(limit_restriction_id: card.limit_restrictions.first.id)
    end

    after do
      clear_enqueued_jobs
      clear_performed_jobs
    end
  end

  describe '#generate_limit_restriction' do
    let(:card) do
      build(
        :card,
        :physical,
        account: account,
        bank_client: 'fbo',
        skip_auto_activate: true
      )
    end

    it 'is called on create' do
      expect(card).to receive(:generate_limit_restriction)
      card.save
    end

    it 'is set to bank limit' do
      expect { card.save }.to change { LimitRestriction.count }.from(0).to(1)
      expect(card.limit_restrictions).to contain_exactly(
        an_object_having_attributes(
          amount_in_cents: account.bank.standard_day_physical_card_limit
        )
      )
    end

    context 'virtual' do
      let(:card) do
        build(
          :card,
          :virtual,
          account: account,
          bank_client: 'fbo',
          skip_auto_activate: true
        )
      end

      it 'defaults to $0 limit' do
        account.update!(first_direct_deposit_at: nil)
        expect { card.save }.to change { LimitRestriction.count }.from(0).to(1)
        expect(card.limit_restrictions.first.amount_in_cents).to eq 1000_00
      end

      it 'is set to bank limit if account qualifies' do
        account.update!(first_direct_deposit_at: 25.hours.ago)
        expect { card.save }.to change { LimitRestriction.count }.from(0).to(1)
        expect(card.limit_restrictions.last.amount_in_cents).to eq(
          account.bank.standard_day_virtual_card_limit
        )
      end
    end
  end

  describe '#estimated_arrives_on' do
    it 'returns the correct estimate if it hasnt shipped yet' do
      expect(card.estimated_arrives_on).to eq 10.days.from_now.to_date
    end

    it 'returns the correct estimate if it has shipped' do
      card.shipped_on = Date.current
      expect(card.estimated_arrives_on).to eq 7.days.from_now.to_date
    end
  end

  describe '#estimated_arrival_range' do
    let(:christmas) { Date.new(2023, 12, 25) }

    before { card.update(created_at: christmas) }

    it 'returns the correct range' do
      expect(card.estimated_arrival_range).to eq(
        # 12/25: holiday
        # 12/26-27: Day 0-1
        # 12/28: Day 2
        # 12/29: Day 3
        # 12/30-31: weekend
        # 1/1: holiday
        # 1/2-4: Day 4-6
        # 1/5: Day 7 ⭐️ (range start)
        # 1/6-7: weekend
        # 1/8-11: Day 8-11
        # 1/12-13: weekend
        # 1/14: Day 12
        # 1/15: holiday
        # 1/16: Day 13
        # 1/17: Day 14 ⭐️ (range end)

        Date.new(2024, 1, 5)..Date.new(2024, 1, 17)
      )
    end
  end

  describe '#shipping_status' do
    it 'returns the correct status if its already been activated' do
      card.update(activated_at: Time.current)
      expect(card.shipping_status).to eq 'delivered'
    end

    it 'returns the correct status if its 2 or fewer business days from creation date' do
      card.update(
        created_at:
          BankingDaysFrom.new(from: Date.current, days_to_add: -1).calculate
      )
      expect(card.shipping_status).to eq 'ordered'
    end

    it 'returns the correct status if its 15 or more business days from creation date' do
      card.update(
        created_at:
          BankingDaysFrom.new(from: Date.current, days_to_add: -16).calculate
      )
      expect(card.shipping_status).to eq 'delivered'
    end
  end

  describe '#instrument_account_update' do
    let!(:card) { create(:card, account: account) }

    it 'is called on update' do
      expect(card.account).to receive(:instrument_update)
      expect(card).to receive(:instrument_account_update).and_call_original
      card.save
    end
  end

  describe '#generate_limit_restriction' do
    it 'does nothing if the card is from miser' do
      card.update(bank_client: 'miser')
      expect(Limits::Upserter).to_not receive(:new)
      card.generate_limit_restriction
    end

    it 'calls the limit upserter' do
      lu = Limits::Upserter.new(limited_object: card)
      expect(lu).to receive(:process)
      expect(Limits::Upserter).to receive(:new).with(
        limited_object: card
      ).and_return lu
      card.generate_limit_restriction
    end
  end

  describe '#update_risk_limits' do
    it 'calls the limits upserter' do
      lu =
        Limits::Upserter.new(
          limited_object: card,
          context: LimitRestriction::RISK_UPDATED_CONTEXT
        )
      expect(lu).to receive(:process)
      expect(Limits::Upserter).to receive(:new).with(
        limited_object: card,
        context: LimitRestriction::RISK_UPDATED_CONTEXT
      ).and_return lu
      card.update_risk_limits
    end

    it 'sets the initial limit timestamp if not set' do
      expect(card.updated_initial_limit_at).to eq nil
      card.update_risk_limits
      expect(card.reload.updated_initial_limit_at).to_not eq nil
    end

    it 'doesnt overwrite the initial limit timestamp if set' do
      t = 1.day.ago.beginning_of_minute
      card.update(updated_initial_limit_at: t)
      card.update_risk_limits
      expect(card.reload.updated_initial_limit_at).to eq t
    end
  end

  describe '#max_limit_in_cents' do
    before do
      card.account.bank.update(
        standard_day_physical_card_limit: 999_12,
        standard_day_virtual_card_limit: 129_99
      )
    end
    it 'returns the correct amount for a physical card' do
      card.update(modality: 'physical')
      expect(card.max_limit_in_cents).to eq 999_12
    end

    it 'returns the correct amount for a virtual card' do
      card.update(modality: 'virtual')
      expect(card.max_limit_in_cents).to eq 129_99
    end
  end

  describe '#limit_type' do
    it 'returns the correct type for a physical card' do
      card.modality = 'physical'
      expect(card.limit_type).to eq 'physical_card'
    end

    it 'returns the correct type for a virtual card' do
      card.modality = 'virtual'
      expect(card.limit_type).to eq 'virtual_card'
    end
  end
end
