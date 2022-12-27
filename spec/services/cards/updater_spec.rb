require 'rails_helper'

RSpec.describe Cards::Updater, :include_vault_client do
  let(:account) { create(:account) }
  let!(:phy_card_product) { create(:card_product, modality: 'physical') }
  let!(:user) do
    account
      .users
      .first
      .tap { |u| u.account_ownerships.update_all(tp_owner_id: 'lolhibbq') }
  end
  let!(:card) do
    create(
      :card,
      account: account,
      user: user,
      tp_id: 'abc123',
      status: 'unactivated',
      card_product: phy_card_product
    )
  end

  let(:subject) { described_class.new(card: card, user: user) }

  describe '#new' do
    it 'requires arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end

    it 'raises an error if the user does not have access to the card' do
      user2 = create(:user)
      expect {
        described_class.new(user: user2, card: card)
      }.to raise_error Exception
    end
  end

  describe '#terminate' do
    it 'requires a reason' do
      expect { subject.terminate }.to raise_error ArgumentError
    end

    it 'returns false with an error if the reason is invalid' do
      expect(subject.terminate(reason: 'because')).to eq false
      expect(subject.errors).to eq [
           { reason: 'Must be a valid termination reason.' }
         ]
    end

    it 'allows other as a reason' do
      expect(account.vault_client.card_api).to receive(:update)
        .with(id: card.tp_id, params: { status: 'terminated' })
        .and_return(
          Vault::Responses::TreasuryPrime.new(
            OpenStruct.new(
              body: { id: card.tp_id, status: 'terminated' }.to_json
            )
          )
        )
      expect(subject.terminate(reason: 'other')).to_not eq false
      expect(subject.errors).to eq []
    end

    context 'for a damaged card' do
      let(:termination_reason) { Card::DAMAGED }

      it 'does not terminate the card' do
        expect { subject.terminate(reason: termination_reason) }.to_not(
          change { card.reload.status }.from(Card::UNACTIVATED)
        )
      end

      it 'records the termination reason' do
        expect { subject.terminate(reason: termination_reason) }.to(
          change { card.reload.termination_reason }
            .from(nil)
            .to(termination_reason)
        )
      end

      it 'sets a replacement_requested_at timestamp on the card' do
        expect { subject.terminate(reason: termination_reason) }.to(
          change { card.reload.replacement_requested_at }
            .from(nil)
            .to(a_kind_of(Time))
        )
      end

      it 'issues a new card to the user for this account' do
        expect { subject.terminate(reason: termination_reason) }.to(
          change { user.cards.reload.where(account: account).count }.by(1)
        )
      end
    end

    context 'for a lost or stolen card' do
      let(:termination_reason) { [Card::LOST, Card::STOLEN].sample }

      it 'terminates the card and records an activity event' do
        expect(account.vault_client.card_api).to receive(:update)
          .with(id: card.tp_id, params: { status: 'terminated' })
          .and_return(
            build :api_response, body: { id: card.tp_id, status: 'terminated' }
          )
        expect(ActivityEvent).to receive(:create)
          .with(
            user: card.user,
            event: "card_#{termination_reason}",
            meta: {
              id: card.id
            }
          )
          .and_call_original
        expect { subject.terminate(reason: termination_reason) }.to change(
          ActivityEvent,
          :count
        ).by(1)
        expect(subject.errors).to eq []
        expect(card.reload.status).to eq 'terminated'
      end

      it 'terminates the existing card and issues a new one when specified' do
        expect(account.vault_client.card_api).to receive(:update)
          .with(id: card.tp_id, params: { status: 'terminated' })
          .and_return(
            Vault::Responses::TreasuryPrime.new(
              OpenStruct.new(
                body: { id: card.tp_id, status: 'terminated' }.to_json
              )
            )
          )
        expect(user).to receive(:owner_id_for_account).with(
          account
        ).and_return 'abc1234'
        issuer =
          Cards::IssuanceRecorder.new(
            user: user,
            account: account,
            card_product: card.card_product
          )
        expect(issuer).to receive(:issue_new_card).and_call_original
        expect(Cards::IssuanceRecorder).to receive(:new).with(
          user: user,
          account: account,
          card_product: card.card_product,
          override_active_check: false,
          skip_auto_enqueue: false
        ).and_return issuer
        expect {
          subject.terminate(reason: termination_reason, issue_new_card: true)
        }.to change(CardIssueRecord, :count).by(1)
        expect(subject.errors).to eq []
        expect(card.reload.status).to eq 'terminated'
      end

      it 'terminates the existing card and safely handles an error when attempting to issue a new one' do
        expect(account.vault_client.card_api).to receive(:update)
          .with(id: card.tp_id, params: { status: 'terminated' })
          .and_return(
            Vault::Responses::TreasuryPrime.new(
              OpenStruct.new(
                body: { id: card.tp_id, status: 'terminated' }.to_json
              )
            )
          )
        issuer =
          Cards::IssuanceRecorder.new(
            user: user,
            account: account,
            card_product: card.card_product
          )
        expect(issuer).to receive(:issue_new_card).and_return CardIssueRecord
                                              .new
        expect(Cards::IssuanceRecorder).to receive(:new).with(
          user: user,
          account: account,
          card_product: card.card_product,
          override_active_check: false,
          skip_auto_enqueue: false
        ).and_return issuer
        expect {
          subject.terminate(reason: termination_reason, issue_new_card: true)
        }.to change(CardIssueRecord, :count).by(0)
        expect(subject.errors).to eq(
          [
            {
              status:
                "Card was canceled, but its replacement couldn't be issued. Please contact your Concierge."
            }
          ]
        )
        expect(card.reload.status).to eq 'terminated'
      end
    end
  end

  describe '#set_pin' do
    it 'requires a pin' do
      expect { subject.set_pin }.to raise_error ArgumentError
    end

    context 'invalid pin' do
      it 'does nothing and sets an error if the pin is too short' do
        expect(subject.set_pin(pin: 1)).to eq false
        expect(subject.errors).to eq [{ pin: 'Your pin must be 4 digits.' }]
      end

      it 'does nothing and sets an error if the pin is too long' do
        expect(subject.set_pin(pin: 12_345)).to eq false
        expect(subject.errors).to eq [{ pin: 'Your pin must be 4 digits.' }]
      end
    end

    context 'valid pin' do
      it 'updates the pin correctly' do
        expect(card.pin_is_set).to eq false
        expect(account.vault_client.card_api).to receive(:update)
          .with(id: card.tp_id, params: { pin: 1234 })
          .and_return(
            Vault::Responses::TreasuryPrime.new(
              OpenStruct.new(
                body: {
                  id: card.tp_id,
                  pin_is_set: true,
                  status: 'active'
                }.to_json
              )
            )
          )
        subject.set_pin(pin: 1234)
        expect(card.reload.pin_is_set).to eq true
      end

      it 'safely handles a TP error' do
        expect(account.vault_client.card_api).to receive(:update)
          .with(id: card.tp_id, params: { pin: 1234 })
          .and_return(
            Vault::Responses::TreasuryPrime.new(
              OpenStruct.new(body: {}.to_json)
            )
          )
        subject.set_pin(pin: 1234)
        expect(card.reload.pin_is_set).to eq false
        expect(subject.errors).to eq [
             { pin: 'Pin could not be set. Please try again later.' }
           ]
      end
    end
  end

  describe '#update_status' do
    it 'requires a status argument' do
      expect { subject.update_status }.to raise_error ArgumentError
    end

    it 'returns an error trying to change terminated card to active' do
      card.update(status: 'terminated')
      expect(subject.update_status(new_status: 'active')).to eq false
      expect(subject.errors).to eq [
           { status: 'Cannot be changed from terminated to active' }
         ]
    end

    it 'returns an error trying to change terminated card to suspended' do
      card.update(status: 'terminated')
      expect(subject.update_status(new_status: 'suspended')).to eq false
      expect(subject.errors).to eq [
           { status: 'Cannot be changed from terminated to suspended' }
         ]
    end

    it 'returns an error trying to change suspended card to terminated' do
      card.update(status: 'suspended')
      expect(subject.update_status(new_status: 'terminated')).to eq false
      expect(subject.errors).to eq [
           { status: 'Cannot be changed from suspended to terminated' }
         ]
    end

    context 'activation' do
      it 'activates the card and generates an activity event' do
        expect(account.vault_client.card_api).to receive(:update)
          .with(id: card.tp_id, params: { status: 'active' })
          .and_return(
            Vault::Responses::TreasuryPrime.new(
              OpenStruct.new(body: { id: card.tp_id, status: 'active' }.to_json)
            )
          )
        expect(ActivityEvent).to receive(:create)
          .with(user: card.user, event: 'card_activated', meta: { id: card.id })
          .and_call_original
        expect { subject.update_status(new_status: 'active') }.to change(
          ActivityEvent,
          :count
        ).by(1)
        expect(subject.errors).to eq []
        expect(card.activated_at).to_not eq nil
        expect(card.reload.status).to eq 'active'
      end
    end

    context 'suspending' do
      it 'suspends the card and generates an activity event' do
        card.update(status: 'active')
        expect(account.vault_client.card_api).to receive(:update)
          .with(id: card.tp_id, params: { status: 'suspended' })
          .and_return(
            Vault::Responses::TreasuryPrime.new(
              OpenStruct.new(
                body: { id: card.tp_id, status: 'suspended' }.to_json
              )
            )
          )
        expect(ActivityEvent).to receive(:create)
          .with(user: card.user, event: 'card_frozen', meta: { id: card.id })
          .and_call_original
        expect { subject.update_status(new_status: 'suspended') }.to change(
          ActivityEvent,
          :count
        ).by(1)
        expect(subject.errors).to eq []
        expect(card.reload.status).to eq 'suspended'
      end
    end

    context 'unsuspending' do
      it 're-activates the card and generates an activity event' do
        card.update(status: 'suspended')
        expect(account.vault_client.card_api).to receive(:update)
          .with(id: card.tp_id, params: { status: 'active' })
          .and_return(
            Vault::Responses::TreasuryPrime.new(
              OpenStruct.new(body: { id: card.tp_id, status: 'active' }.to_json)
            )
          )
        expect(ActivityEvent).to receive(:create)
          .with(user: card.user, event: 'card_unfrozen', meta: { id: card.id })
          .and_call_original
        expect { subject.update_status(new_status: 'active') }.to change(
          ActivityEvent,
          :count
        ).by(1)
        expect(subject.errors).to eq []
        expect(card.reload.status).to eq 'active'
      end
    end

    context 'treasury error' do
      it 'records the error and returns' do
        expect(account.vault_client.card_api).to receive(:update)
          .with(id: card.tp_id, params: { status: 'active' })
          .and_return(
            Vault::Responses::TreasuryPrime.new(
              OpenStruct.new(body: {}.to_json)
            )
          )
        expect(account.vault_client.card_api).to receive(:get)
          .with(id: card.tp_id)
          .and_return(
            Vault::Responses::TreasuryPrime.new(
              OpenStruct.new(body: {}.to_json)
            )
          )
        expect(ActivityEvent).to_not receive(:create)
        subject.update_status(new_status: 'active')
        expect(subject.errors).to eq [
             { status: 'Status could not be changed. Please try again later.' }
           ]
        expect(card.reload.status).to eq 'unactivated'
      end
    end

    context 'when activating a replacement card with other physical card active' do
      let!(:other_card) do
        create(
          :card,
          account: account,
          user: user,
          tp_id: 'abc321',
          status: Card::ACTIVE,
          card_product: phy_card_product
        )
      end

      let!(:other_account_card) do
        create(
          :card,
          account: create(:account, owners: [user]),
          user: user,
          tp_id: 'abc456',
          status: Card::ACTIVE,
          card_product: phy_card_product
        )
      end

      it 'terminates other active card' do
        expect { subject.update_status(new_status: Card::ACTIVE) }.to(
          change { other_card.reload.status }
            .from(Card::ACTIVE)
            .to(Card::TERMINATED)
        )
      end

      it 'does not terminate other accounts active card' do
        expect { subject.update_status(new_status: Card::ACTIVE) }.to_not(
          change { other_account_card.reload.status }.from(Card::ACTIVE)
        )
      end

      it 'activates specified card' do
        subject.update_status(new_status: Card::ACTIVE)
        expect(subject.errors).to eq []
        expect(card.reload.status).to eq 'active'
      end

      context 'previous card could not be terminated' do
        before do
          allow(vault_client.card_api).to receive(:update)
            .with(id: other_card.tp_id, params: { status: Card::TERMINATED })
            .and_return(
              build :api_response,
                    status: 502,
                    body: {
                      error: 'bad gateway bru'
                    }
            )
        end

        it 'does not activate specified card' do
          expect { subject.update_status(new_status: Card::ACTIVE) }.to_not(
            change { card.reload.status }.from(Card::UNACTIVATED)
          )
          expect(subject.errors).to eq [
               {
                 status:
                   'Existing card could not be terminated. Please try again later.'
               }
             ]
        end
      end
    end
  end
end
