# == Schema Information
#
# Table name: counterparties
#
#  id                            :bigint           not null, primary key
#  account_type                  :string           not null
#  city                          :string
#  context                       :string           default("transfer"), not null
#  deleted_at                    :datetime
#  email                         :string
#  identity_passed               :boolean          default(FALSE), not null
#  last_available_balance        :integer          default(0), not null
#  last_balance_updates_at       :datetime
#  last_current_balance          :integer          default(0), not null
#  linked                        :boolean          default(TRUE), not null
#  mask                          :string
#  name                          :string
#  name_on_account               :string           not null
#  plaid_access_token            :string
#  plaid_identity_names          :string
#  plaid_institution_name        :string
#  plaid_public_token            :string
#  plaid_verification_expired_at :datetime
#  plaid_verification_status     :string
#  postal_code                   :string
#  scope                         :string           default("personal")
#  state                         :string
#  street_line_1                 :string
#  street_line_2                 :string
#  created_at                    :datetime         not null
#  updated_at                    :datetime         not null
#  account_id                    :integer
#  creator_id                    :integer          not null
#  deleted_by_id                 :integer
#  original_object_id            :integer
#  plaid_account_id              :string
#  plaid_institution_id          :string
#  plaid_webhook_id              :string
#  tp_id                         :string
#
# Indexes
#
#  index_counterparties_on_account_id                     (account_id)
#  index_counterparties_on_context                        (context)
#  index_counterparties_on_creator_id                     (creator_id)
#  index_counterparties_on_deleted_at                     (deleted_at)
#  index_counterparties_on_identity_passed                (identity_passed)
#  index_counterparties_on_last_balance_updates_at        (last_balance_updates_at)
#  index_counterparties_on_linked                         (linked)
#  index_counterparties_on_plaid_access_token             (plaid_access_token)
#  index_counterparties_on_plaid_account_id               (plaid_account_id)
#  index_counterparties_on_plaid_verification_expired_at  (plaid_verification_expired_at)
#  index_counterparties_on_tp_id                          (tp_id)
#

require 'rails_helper'

RSpec.describe Counterparty, type: :model do
  let(:account) { create(:account) }
  let(:user) { create(:user) }
  let!(:cp) { create(:counterparty, creator: user) }

  before do
    AccessibleCounterparty.create(
      counterparty: cp, user: user, added_by_id: user.id
    )
  end

  describe '#after_save' do
    let(:message_handler) { double :message_handler, handle: true }
    let!(:subscriber) do
      Notifications::Event.subscribe(
        Notifications::Event::FUNDING_OPTIONS_UPDATED
      ) { |payload| message_handler.handle(payload) }
    end
    after { Notifications::Event.unsubscribe(subscriber) }

    it 'instruments a FUNDING_OPTIONS_UPDATED event' do
      expect(message_handler).to receive(:handle).with(
        OpenStruct.new(account_id: cp.account.id)
      )
      cp.update!(name: 'New name')
    end
  end

  describe '.active' do
    it 'returns non-deleted counterparties' do
      deleted =
        create(
          :counterparty,
          creator: user,
          deleted_at: Time.now.utc,
          deleted_by_id: user.id
        )
      expect(user.counterparties.pluck(:id)).to match_array [cp.id, deleted.id]
      expect(user.counterparties.active.pluck(:id)).to eq [cp.id]
    end
  end

  describe '.eligible_for_ach_update' do
    it 'returns unusable but linked counterparties that havent expired' do
      cp.update(linked: true, plaid_access_token: 'abc123')
      expect(Counterparty.eligible_for_ach_update).to eq [cp]
    end

    it 'doesnt return linked counterparties where auth has expired' do
      cp.update(
        linked: true,
        plaid_access_token: 'abc123',
        plaid_verification_expired_at: 1.day.ago
      )
      expect(Counterparty.eligible_for_ach_update).to be_empty
    end

    it 'doesnt return counterparties that have a tp_id' do
      cp.update(linked: true, plaid_access_token: 'abc123', tp_id: '123')
      expect(Counterparty.eligible_for_ach_update).to be_empty
    end
  end

  describe '#normalize_email' do
    it 'is called on create' do
      cp = build(:counterparty, creator: user, email: 'EMAIL@email.com')
      cp.save
      expect(cp.email).to eq 'email@email.com'
    end

    it 'is called on normal updates' do
      cp.update(email: 'EMAIL@email.com')
      expect(cp.email).to eq 'email@email.com'
    end
  end

  describe '#flag_unlinked' do
    let(:counterparty) { create(:counterparty, creator: user, linked: true) }

    it 'sets linked to false' do
      expect { counterparty.flag_unlinked }.to(
        change { counterparty.linked }.to(false)
      )
    end

    it 'creates an activity event for the creator' do
      expect { counterparty.flag_unlinked }.to(
        change do
          counterparty
            .creator
            .activity_events
            .where(event: Activity::Counterparties::Unlinked::EVENT)
            .count
        end.by(1)
      )
    end

    it 'doesnt create an activity event if already unlinked' do
      counterparty.update(linked: false)
      expect { counterparty.flag_unlinked }.to_not(
        change do
          ActivityEvent.where(
            event: Activity::ExternalAccounts::Unlinked::EVENT
          ).count
        end
      )
    end
  end

  describe '#balances' do
    it 'returns the presented output of the balance presenter' do
      r =
        OpenStruct.new(
          current_balance: 10_000,
          available_balance: 9000,
          last_updated_at: 5.minutes.ago
        )
      bp = Counterparties::BalancePresenter.new(counterparty: cp)
      expect(bp).to receive(:present).and_return r
      expect(Counterparties::BalancePresenter).to receive(:new).with(
        counterparty: cp
      ).and_return bp
      expect(cp.balances).to eq r
    end
  end

  describe '#update_balances' do
    it 'returns the result of fetching the new balance snapshots' do
      r =
        OpenStruct.new(
          current_balance: 10_000,
          available_balance: 9000,
          last_updated_at: 5.minutes.ago
        )
      bp = Counterparties::Balance.new(counterparty: cp)
      expect(bp).to receive(:fetch).and_return r
      expect(Counterparties::Balance).to receive(:new).with(
        counterparty: cp
      ).and_return bp
      expect(cp.update_balances).to eq r
    end
  end

  describe '#usable?' do
    it 'returns false if there is no tp_id' do
      expect(cp.usable?).to eq false
    end

    it 'returns true if there is a tp_id' do
      cp.tp_id = 'abc123'
      expect(cp.usable?).to eq true
    end
  end

  describe '#active?' do
    it 'returns false if the counterparty was deleted' do
      cp.deleted_at = Time.now.utc
      expect(cp.active?).to eq false
    end

    it 'returns true when not deleted' do
      expect(cp.active?).to eq true
    end
  end

  describe '#logo_base64' do
    it 'returns nil if there is no pfm institution' do
      expect(cp.logo_base64).to eq nil
    end

    it 'returns the pfm institution logo if present' do
      cp.pfm_institution =
        PfmInstitution.new(name: 'bleh', logo_base64: 'heee heeee')
      expect(cp.logo_base64).to eq 'heee heeee'
    end
  end

  describe '#brand_color' do
    it 'returns nil if there is no pfm institution' do
      expect(cp.brand_color).to eq nil
    end

    it 'returns the pfm institution logo if present' do
      cp.pfm_institution =
        PfmInstitution.new(name: 'bleh', primary_color: '#333333')
      expect(cp.brand_color).to eq '#333333'
    end
  end

  describe '#all_transfers' do
    let(:goal) { create(:goal, account: cp.account, creator: cp.creator) }
    let!(:from_transfer) do
      create(
        :transfer,
        from: cp,
        to: goal,
        amount_in_cents: 100,
        process_on: Date.today,
        service: 'standard',
        creator: cp.creator,
        status: 'hold'
      )
    end
    let!(:to_transfer) do
      create(
        :transfer,
        from: goal,
        to: cp,
        amount_in_cents: 100,
        process_on: Date.today,
        service: 'standard',
        creator: cp.creator,
        status: 'hold'
      )
    end

    it 'returns both from and to transfers' do
      expect(cp.all_transfers).to match_array [from_transfer, to_transfer]
    end
  end

  describe '#process_holds' do
    let(:goal) { create(:goal, account: account, creator: cp.creator) }
    let(:transfer) do
      create(
        :transfer,
        from: cp,
        to: goal,
        amount_in_cents: 100,
        process_on: Date.today,
        service: 'standard',
        creator: cp.creator,
        status: 'hold'
      )
    end

    it 'returns successfully if there are no pending holds' do
      expect { cp.process_holds }.to_not raise_error
    end

    it 'tells each held transfer to enqueue itself' do
      expect(cp).to receive(:usable?).and_return true
      expect(cp).to receive(:all_transfers).and_return [transfer]
      expect(transfer).to receive(:enqueue)
      cp.process_holds
    end

    it 'is called when the tp_id is updated' do
      expect(cp).to receive(:process_holds)
      cp.update(tp_id: 'abc123')
    end

    it 'returns false if the cp is made unusable' do
      expect(cp).to receive(:usable?).and_return false
      expect(cp.process_holds).to eq false
    end

    it 'returns false if the cp is deleted' do
      expect(cp).to receive(:usable?).and_return true
      expect(cp).to receive(:active?).and_return false
      expect(cp.process_holds).to eq false
    end
  end
end
