# == Schema Information
#
# Table name: counterparties
#
#  id                                   :bigint           not null, primary key
#  account_type                         :string           not null
#  astra_address_verified               :boolean          default(FALSE)
#  astra_interchange_category           :string
#  astra_pull_enabled                   :boolean          default(FALSE)
#  astra_push_enabled                   :boolean          default(FALSE)
#  astra_removed                        :boolean          default(FALSE)
#  astra_status                         :string
#  balances_supported                   :boolean
#  bank_city                            :string
#  bank_name                            :string
#  bank_postal_code                     :string
#  bank_state                           :string
#  bank_street_line_1                   :string
#  bank_street_line_2                   :string
#  blacklisted_at                       :datetime
#  cached_routing_number                :string
#  city                                 :string
#  context                              :string           default("transfer"), not null
#  deleted_at                           :datetime
#  email                                :string
#  encrypted_account_number             :string
#  expiration_date                      :date
#  identity_passed                      :boolean          default(FALSE), not null
#  internal_notes                       :string
#  last_available_balance               :integer          default(0), not null
#  last_balance_updates_at              :datetime
#  last_current_balance                 :integer          default(0), not null
#  linked                               :boolean          default(TRUE), not null
#  mask                                 :string
#  name                                 :string
#  name_on_account                      :string           not null
#  payment_method                       :string           default("ach")
#  plaid_access_token                   :string
#  plaid_client                         :string
#  plaid_data_first_load_at             :datetime
#  plaid_historical_update_completed_at :datetime
#  plaid_institution_name               :string
#  plaid_link_offline                   :boolean          default(FALSE), not null
#  plaid_provided_balance               :boolean          default(FALSE), not null
#  plaid_public_token                   :string
#  plaid_status                         :string
#  plaid_supported_products             :text             default([]), is an Array
#  plaid_verification_expired_at        :datetime
#  plaid_verification_status            :string
#  postal_code                          :string
#  risk_score                           :string
#  risk_updated_at                      :datetime
#  sardine_initially_synced_at          :datetime
#  sardine_status                       :string
#  sardine_synced_at                    :datetime
#  scope                                :string           default("personal")
#  state                                :string
#  street_line_1                        :string
#  street_line_2                        :string
#  tokenized_card_number                :string
#  tokenized_card_security_code         :string
#  zeta_identity_assessment             :string           default("unknown"), not null
#  created_at                           :datetime         not null
#  updated_at                           :datetime         not null
#  account_id                           :integer
#  archived_tp_id                       :string
#  astra_id                             :string
#  creator_id                           :integer          not null
#  deleted_by_id                        :integer
#  plaid_account_id                     :string
#  plaid_institution_id                 :string
#  plaid_webhook_id                     :string
#  risk_overrider_id                    :integer
#
# Indexes
#
#  cp_astra_unique                                        (astra_id,creator_id,deleted_at) UNIQUE
#  index_counterparties_on_account_id                     (account_id)
#  index_counterparties_on_account_id_and_context         (account_id,context) UNIQUE
#  index_counterparties_on_archived_tp_id                 (archived_tp_id)
#  index_counterparties_on_astra_id                       (astra_id)
#  index_counterparties_on_astra_status                   (astra_status)
#  index_counterparties_on_blacklisted_at                 (blacklisted_at)
#  index_counterparties_on_cached_routing_number          (cached_routing_number)
#  index_counterparties_on_context                        (context)
#  index_counterparties_on_creator_id                     (creator_id)
#  index_counterparties_on_deleted_at                     (deleted_at)
#  index_counterparties_on_encrypted_account_number       (encrypted_account_number)
#  index_counterparties_on_identity_passed                (identity_passed)
#  index_counterparties_on_last_balance_updates_at        (last_balance_updates_at)
#  index_counterparties_on_linked                         (linked)
#  index_counterparties_on_payment_method                 (payment_method)
#  index_counterparties_on_plaid_access_token             (plaid_access_token)
#  index_counterparties_on_plaid_account_id               (plaid_account_id)
#  index_counterparties_on_plaid_verification_expired_at  (plaid_verification_expired_at)
#  index_counterparties_on_risk_score                     (risk_score)
#  index_counterparties_on_sardine_synced_at              (sardine_synced_at)
#  index_counterparties_on_zeta_identity_assessment       (zeta_identity_assessment)
#

require 'rails_helper'

RSpec.describe Counterparty, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:cp) { create(:counterparty, creator: user) }

  describe 'validations' do
    describe 'context' do
      let(:account_2) { create :account }
      let!(:internal_1) do
        create :counterparty,
               account: account,
               context: 'internal',
               creator: user
      end
      let!(:paysomeone_1) do
        create :counterparty,
               account: account,
               context: 'paysomeone',
               creator: user
      end
      let!(:transfer_1) do
        create :counterparty,
               account: account,
               context: 'transfer',
               creator: user
      end

      it 'checks uniqueness if the counterparty is internal',
         :aggregate_failures do
        expect(internal_1).to be_valid
        internal_2 =
          build :counterparty,
                account: account,
                context: 'internal',
                creator: user
        expect(internal_2).to_not be_valid
        expect(internal_2.errors.full_messages).to eq [
             'Context "internal" counterparty already exists for this account'
           ]
      end
    end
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
        OpenStruct.new(account_id: account.id, user_id: user.id, async?: true)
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

  describe '.visible' do
    it 'returns non-internal counterparties' do
      internal = create(:counterparty, creator: user, context: :internal)
      expect(user.counterparties.pluck(:id)).to match_array [cp.id, internal.id]
      expect(user.counterparties.visible.pluck(:id)).to eq [cp.id]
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
  end

  describe '#bank_address' do
    context 'when bank address fields are present' do
      let(:cp) do
        create :counterparty,
               creator: user,
               bank_city: 'Banktown',
               bank_postal_code: '12345',
               bank_state: 'DE',
               bank_street_line_1: '1 Bank Lane',
               bank_street_line_2: 'Floor 1'
      end

      it 'returns an address object w/correct fields' do
        expect(cp.bank_address).to have_attributes(
          city: 'Banktown',
          postal_code: '12345',
          state: 'DE',
          street_line_1: '1 Bank Lane',
          street_line_2: 'Floor 1'
        )
      end
    end

    context 'when bank address fields are not present' do
      let(:cp) { create :counterparty, creator: user }

      it 'returns an address object w/correct fields' do
        expect(cp.bank_address).to have_attributes(
          city: nil,
          postal_code: nil,
          state: nil,
          street_line_1: nil,
          street_line_2: nil
        )
      end
    end
  end

  describe '#address' do
    context 'when address fields are present' do
      let(:cp) do
        create :counterparty,
               creator: user,
               city: 'Banktown',
               postal_code: '12345',
               state: 'DE',
               street_line_1: '1 Bank Lane',
               street_line_2: 'Floor 1'
      end

      it 'returns an address object w/correct fields' do
        expect(cp.address).to have_attributes(
          city: 'Banktown',
          postal_code: '12345',
          state: 'DE',
          street_line_1: '1 Bank Lane',
          street_line_2: 'Floor 1'
        )
      end
    end

    context 'when bank address fields are not present' do
      let(:cp) { create :counterparty, creator: user }

      it 'returns an address object w/correct fields' do
        expect(cp.address).to have_attributes(
          city: nil,
          postal_code: nil,
          state: nil,
          street_line_1: nil,
          street_line_2: nil
        )
      end
    end
  end

  context 'Payment methods' do
    it 'defines wire?' do
      expect(cp.wire?).to eq false
    end

    it 'defines ach?' do
      expect(cp.ach?).to eq true
    end

    it 'defines the wire scope' do
      expect(Counterparty.respond_to?(:wire)).to eq true
    end

    it 'defines the ach scope' do
      expect(Counterparty.respond_to?(:ach)).to eq true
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
        counterparty: cp,
        realtime_balances: false
      ).and_return bp
      expect(cp.update_balances).to eq r
    end
  end

  describe 'update_risk_score' do
    let(:admin) { create(:admin) }

    it 'raises an error if the risk score is invalid' do
      expect { cp.update_risk_score('blah') }.to raise_error(
        Exception,
        'blah is not a valid risk score'
      )
    end

    context 'without admin override' do
      it 'updates the risk score' do
        expect { cp.update_risk_score('low') }.to change(cp, :risk_score)
          .from(nil)
          .to('low')
        expect(cp.risk_updated_at).to_not eq nil
      end

      it 'updates the admin override when provided' do
        expect { cp.update_risk_score('low', risk_overrider: admin) }.to change(
            cp,
            :risk_score
          )
          .from(nil)
          .to('low')
        expect(cp.risk_overrider).to eq admin
        expect(cp.risk_updated_at).to_not eq nil
      end
    end
    context 'when admin has overriden' do
      before { cp.update(risk_score: 'high', risk_overrider: admin) }

      it 'doesnt change the risk score' do
        expect { cp.update_risk_score('low') }.to_not change(cp, :risk_score)
      end

      it 'changes the risk score when bypassing override' do
        expect {
          cp.update_risk_score('low', bypass_override_lockout: true)
        }.to change(cp, :risk_score).from('high').to('low')
        expect(cp.risk_updated_at).to_not eq nil
      end

      it 'changes the risk overrider when it was overriden by someone else' do
        admin2 = create(:admin)
        expect(cp.risk_overrider).to eq admin
        cp.update_risk_score(
          'low',
          risk_overrider: admin2,
          bypass_override_lockout: true
        )
        expect(cp.risk_overrider).to eq admin2
      end
    end
  end

  describe '#usable?' do
    it 'returns false if there is no tp_id' do
      cp.external_keys.destroy_all
      expect(cp.usable?).to eq false
    end

    it 'returns true if there is a tp_id' do
      expect(cp.usable?).to eq true
    end

    context 'for a check' do
      let(:cp) do
        create :counterparty,
               :check,
               creator: user,
               city: 'Banktown',
               postal_code: '12345',
               state: 'DE',
               street_line_1: '1 Bank Lane',
               street_line_2: 'Floor 1'
      end

      it 'returns true if address is usable' do
        expect(cp.usable?).to be true
      end

      it 'returns false if address is unusable' do
        cp.update(postal_code: nil)
        expect(cp.usable?).to be false
      end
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
      cp.plaid_institution =
        PlaidInstitution.new(name: 'bleh', logo_base64: 'heee heeee')
      expect(cp.logo_base64).to eq 'heee heeee'
    end
  end

  describe '#brand_color' do
    it 'returns nil if there is no pfm institution' do
      expect(cp.brand_color).to eq nil
    end

    it 'returns the pfm institution logo if present' do
      cp.plaid_institution =
        PlaidInstitution.new(name: 'bleh', primary_color: '#333333')
      expect(cp.brand_color).to eq '#333333'
    end
  end

  describe '#all_transfers' do
    let(:goal) { create(:goal, account: account, creator: cp.creator) }
    let!(:from_transfer) do
      create(
        :transfer,
        from: cp,
        to: goal,
        amount_in_cents: 100,
        process_on: Date.current,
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
        process_on: Date.current,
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
        process_on: Date.current,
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

  describe '#update_funding_options' do
    it 'triggers on create' do
      cp = build(:counterparty, creator: user)
      expect(cp).to receive(:update_funding_options)
      cp.save
    end

    it 'triggers on balance update' do
      expect(cp).to receive(:update_funding_options)
      cp.update(last_available_balance: 100)
    end

    it 'triggers on name' do
      expect(cp).to receive(:update_funding_options)
      cp.update(name: 'lame account')
    end

    it 'triggers on plaid institution' do
      expect(cp).to receive(:update_funding_options)
      cp.update(plaid_institution_name: 'lame bank')
    end

    it 'triggers on deletion' do
      expect(cp).to receive(:update_funding_options)
      cp.update(deleted_at: Time.current)
    end
  end
end
