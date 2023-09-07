require 'rails_helper'

RSpec.describe Accounts::IssueCards do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:subject) do
    described_class.new(account: account, modality: CardProduct::PHYSICAL_KEY)
  end

  before { account.account_ownerships.where.not(user_id: user.id).destroy_all }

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
    it 'returns an error and does nothing if the account is not eligible for physical cards' do
      account.bank_features.find_by(name: 'physical_cards').destroy
      expect { subject.process }.to_not change(CardIssueRecord, :count)
      expect(subject.errors).to eq [subject.default_message]
    end

    it 'handles issuing cards for account owners' do
      card =
        create(
          :card,
          user: user,
          account: account,
          card_product: subject.card_product,
          tp_id: 'abc123'
        )
      cir =
        create(
          :card_issue_record,
          user: user,
          account: account,
          card_product: subject.card_product
        )
      ir =
        Cards::IssuanceRecorder.new(
          user: user,
          account: account,
          card_product: subject.card_product
        )
      expect(ir).to receive(:issue_new_card).and_return cir
      expect(Cards::IssuanceRecorder).to receive(:new).with(
        user: user,
        account: account,
        card_product: subject.card_product,
        skip_auto_enqueue: true
      ).and_return ir
      iss = Cards::Issuer.new(card_issue_record: cir)
      expect(iss).to receive(:process).and_return true
      expect(iss).to receive(:card).at_least(1).times.and_return card
      expect(Cards::Issuer).to receive(:new).with(
        card_issue_record: cir
      ).and_return iss
      expect(account.cards_issued?).to eq false
      subject.process
      expect(subject.errors).to eq []
      expect(subject.cards).to eq [card]
      expect(account.reload.cards_issued?).to eq true
    end

    context 'both users hit the service at the same time' do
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
  end
end
