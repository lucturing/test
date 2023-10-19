require 'rails_helper'

RSpec.describe Accounts::IssueCards, :include_vault_client do
  let(:account) { create(:account, include_tp_owner_ids: true) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }

  subject do
    described_class.new(
      account: account,
      modality: CardProduct::PHYSICAL_KEY,
      initiating_user: user
    )
  end

  describe '#card_product' do
    context 'joint account' do
      it 'returns the expected card product for joint physical' do
        cp =
          create(
            :card_product,
            modality: 'physical',
            external_id: 'abc123',
            bank_client: 'fbo',
            eligible_joint: true,
            default: true
          )
        expect(subject.card_product).to eq cp
      end
    end

    context 'individual account' do
      before { account.update(account_type: 'individual') }
      it 'returns the expected card product for individual physical' do
        cp =
          create(
            :card_product,
            modality: 'physical',
            external_id: 'abc123',
            bank_client: 'fbo',
            eligible_joint: false,
            eligible_individual: true,
            default: true
          )
        expect(subject.card_product).to eq cp
      end
    end
  end

  describe '#process' do
    let!(:card_product) do
      create(
        :card_product,
        modality: 'physical',
        external_id: 'abc123',
        bank_client: 'fbo',
        eligible_joint: true,
        default: true
      )
    end

    it 'returns an error and does nothing if the account is not eligible for physical cards' do
      account.bank_features.find_by(name: 'physical_cards').destroy
      expect { subject.process }.to_not change(CardIssueRecord, :count)
      expect(subject.errors).to eq [subject.default_message]
    end

    it 'handles issuing cards for account owners when no address changes are in flight',
       :aggregate_failures do
      # Need cards to have different TP IDs
      allow(vault_client.card_api).to receive(:create).and_return(
        Vault::Responses::Generic.new(
          OpenStruct.new(
            status: 200,
            body: {
              id: SecureRandom.hex,
              status: 'issued',
              last4: '1234',
              pin_is_set: false
            }.to_json
          )
        ),
        Vault::Responses::Generic.new(
          OpenStruct.new(
            status: 200,
            body: {
              id: SecureRandom.hex,
              status: 'issued',
              last4: '1234',
              pin_is_set: false
            }.to_json
          )
        )
      )

      expect(user.cards.physical.count).to eq 0
      expect(partner.cards.physical.count).to eq 0
      expect { subject.process }.to(
        change { account.reload.cards_issued? }.from(false).to(true)
      )
      expect(subject.errors).to eq []
      expect(user.reload.cards.physical.count).to eq 1
      expect(partner.reload.cards.physical.count).to eq 1
    end

    context 'when the current user has an address change in flight' do
      let!(:card_product) do
        create(
          :card_product,
          modality: 'physical',
          external_id: 'abc123',
          bank_client: 'fbo',
          eligible_joint: true,
          default: true
        )
      end

      let!(:address_change) do
        create(
          :info_change_request,
          :pending,
          user: user,
          apply_to: [InfoChangeRequest::MAILING]
        )
      end

      it 'returns an error and does nothing' do
        expect { subject.process }.to_not change(CardIssueRecord, :count)
        expect(subject.errors).to eq [
             'Please complete your pending address change request before issuing a card.'
           ]
      end
    end

    context 'when other users have address changes in flight' do
      let!(:card_product) do
        create(
          :card_product,
          modality: 'physical',
          external_id: 'abc123',
          bank_client: 'fbo',
          eligible_joint: true,
          default: true
        )
      end

      let!(:address_change) do
        create(
          :info_change_request,
          :pending,
          user: account.users.last,
          apply_to: [InfoChangeRequest::MAILING]
        )
      end

      it 'only issues cards for users without address changes in flight',
         :aggregate_failures do
        expect { subject.process }.to change(CardIssueRecord, :count).by(1)
        expect(user.reload.cards.physical.count).to eq 1
        expect(account.users.last.reload.cards.physical.count).to eq 0
        expect(subject.errors).to eq []
      end
    end

    context 'both users hit the service at the same time' do
      before do
        account.account_ownerships.where.not(user_id: user.id).destroy_all
      end
      it 'only issues one card per user' do
        expect_any_instance_of(Cards::IssuanceRecorder).to receive(
          :issue_new_card
        ).once { create :card_issue_record, account: account, user: user }
        expect_any_instance_of(Cards::Issuer).to receive(:process).once

        RedisMutex.with_lock("account-#{account.id}-issue_cards") do
          expect { subject.process }.to_not change(CardIssueRecord, :count)
        end
        expect { subject.process }.to change(CardIssueRecord, :count).by(1)
      end
    end

    context 'when the account has already issued cards' do
      before { account.update(cards_issued_at: Time.current) }

      it 'does nothing' do
        expect { subject.process }.to_not change(CardIssueRecord, :count)
      end

      context 'when the account has issued cards but issuance check is skipped' do
        subject do
          described_class.new(
            account: account,
            modality: CardProduct::PHYSICAL_KEY,
            initiating_user: user,
            skip_issuable_check: true
          )
        end

        let!(:existing_card) do
          create(
            :card,
            account: account,
            user: partner,
            card_product: card_product,
            modality: 'physical'
          )
        end

        it 'issues cards to users that do not yet have cards' do
          expect { subject.process }.to change(CardIssueRecord, :count).by(1)
          expect(partner.reload.cards.physical.count).to eq 1
          expect(user.reload.cards.physical.count).to eq 1
        end
      end
    end
  end
end
