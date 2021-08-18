# == Schema Information
#
# Table name: accounts
#
#  id                             :bigint           not null, primary key
#  bank_client                    :string           default("miser"), not null
#  bill_reserve_target_in_cents   :integer          default(0), not null
#  bill_reserve_window_days       :integer          default(14), not null
#  cards_issued_at                :datetime
#  close_requested_at             :datetime
#  close_requester_type           :string
#  closed_at                      :datetime
#  closed_for_fraud               :boolean          default(FALSE), not null
#  closer_type                    :string
#  closure_reason                 :string
#  demo                           :boolean          default(FALSE), not null
#  first_ach_deposit_available_at :datetime
#  first_ach_deposit_posted_at    :datetime
#  first_ach_deposit_processed_at :datetime
#  first_debited_at               :datetime
#  first_transaction_at           :datetime
#  initially_funded_at            :datetime
#  last_available_balance         :integer          default(0), not null
#  last_balance_updates_at        :datetime
#  last_current_balance           :integer          default(0), not null
#  last_transaction_posted_at     :datetime
#  last_updated_at                :datetime
#  mask                           :integer
#  name                           :string
#  possible_close_date            :date
#  product_code                   :string           default("personal_checking"), not null
#  status                         :string           not null
#  tp_funded                      :boolean
#  tp_locked                      :boolean
#  tp_type                        :string
#  virtual_cards_issued_at        :datetime
#  created_at                     :datetime
#  updated_at                     :datetime
#  account_application_id         :integer          not null
#  close_requester_id             :integer
#  closer_id                      :integer
#  tp_id                          :string           not null
#
# Indexes
#
#  index_accounts_on_account_application_id  (account_application_id)
#  index_accounts_on_cards_issued_at         (cards_issued_at)
#  index_accounts_on_close_requested_at      (close_requested_at)
#  index_accounts_on_closed_at               (closed_at)
#  index_accounts_on_closed_for_fraud        (closed_for_fraud)
#  index_accounts_on_demo                    (demo)
#  index_accounts_on_first_debited_at        (first_debited_at)
#  index_accounts_on_first_transaction_at    (first_transaction_at)
#  index_accounts_on_last_updated_at         (last_updated_at)
#  index_accounts_on_tp_id                   (tp_id) UNIQUE
#

require 'rails_helper'
require 'support/shared_examples/a_migratable_model'

RSpec.describe Account, type: :model do
  let(:account) { create(:account) }

  it_behaves_like 'a migratable model' do
    let(:first_record) { create(:account) }
    let(:second_record) { create(:account) }
  end

  describe '#generate_bill_info_initial_state' do
    let(:account) { build(:account) }
    it 'is called on create' do
      expect(account.persisted?).to eq false
      expect(account).to receive(:generate_bill_info_initial_state)
      account.save
    end

    it 'creates the correct bill info object with expected attributes' do
      account.save
      expect(account.bill_info).to_not eq nil
      expect(account.bill_info.data).to eq BillInfo::INITIAL_STATE
    end
  end

  describe '#generate_limit_restrictions' do
    let(:account) { build(:account) }
    it 'is called on create' do
      expect(account.persisted?).to eq false
      expect(account).to receive(:generate_limit_restrictions)
      account.save
    end

    it 'safely executes' do
      account.save
      expect(account.persisted?).to eq true
      expect(account.reload.limit_restrictions.count).to eq 3
    end
  end

  describe '#mark_first_tranasction' do
    let(:tx) { create(:tran, account: account) }

    it 'requires an argument' do
      expect { account.mark_first_transaction }.to raise_error ArgumentError
    end

    it 'updates the timestamp on the account' do
      expect { account.mark_first_transaction(transaction: tx) }.to change(
        account,
        :first_transaction_at
      ).to(tx.occurred_at)
    end
  end

  describe '#instrument_update' do
    it 'is called on update' do
      expect(account).to receive(:instrument_update)
      account.update!(name: 'lolcats')
    end

    describe 'balance information' do
      let(:user) { account.users.first }
      let(:partner) { account.users.last }
      let(:message_handler) { double(:message_handler, do_stuff_with: nil) }
      let!(:subscriber) do
        Notifications::Event.subscribe(
          Notifications::Event::ACCOUNT_UPDATED
        ) { |payload| message_handler.do_stuff_with(payload.to_h) }
      end
      after { Notifications::Event.unsubscribe(subscriber) }

      context 'when balance has not changed' do
        it 'instruments an event for each account owner' do
          account.update!(name: 'New Kitten Fund')

          expect(message_handler).to have_received(:do_stuff_with)
            .with(id: account.id, user_id: user.id, balance_changed?: false)
            .once
          expect(message_handler).to have_received(:do_stuff_with)
            .with(id: account.id, user_id: partner.id, balance_changed?: false)
            .once
        end
      end

      context 'when balance has changed' do
        it 'instruments an event for each account owner' do
          account.update!(last_available_balance: 1_000_000)

          expect(message_handler).to have_received(:do_stuff_with)
            .with(id: account.id, user_id: user.id, balance_changed?: true)
            .once
          expect(message_handler).to have_received(:do_stuff_with)
            .with(id: account.id, user_id: partner.id, balance_changed?: true)
            .once
        end
      end
    end
  end

  describe '#issue_cards' do
    let(:user) { account.users.first }
    let(:partner) { account.users.last }

    before { partner.destroy }

    it 'issues the cards' do
      user
        .account_ownerships
        .find_by(account: account)
        .update(tp_owner_id: '1234')
      expect(account.cards_issued_at).to eq nil
      expect(user.cards).to_not be_present
      issuer = Cards::IssuanceRecorder.new(user: user, account: account)
      expect(issuer).to receive(:issue_first_card).and_call_original
      expect(Cards::IssuanceRecorder).to receive(:new).with(
        user: user,
        account: account,
        skip_notifications: false
      ).and_return issuer
      expect { account.issue_cards }.to change(CardIssueRecord, :count).by(1)

      cir = user.reload.card_issue_records.last
      expect(cir.account).to eq account
      expect(account.cards_issued_at).to_not eq nil
    end
  end

  describe '#issue_virtual_cards' do
    let(:user) { account.users.first }
    let(:partner) { account.users.last }
    let!(:virtual_card_product) { create(:card_product, modality: 'virtual') }

    before { partner.destroy }
    context 'miser' do
      it 'doesnt issue cards' do
        expect(account.bank_client).to eq Vault::Client::TP_MISER_KEY
        expect { account.issue_virtual_cards }.to change(
          CardIssueRecord,
          :count
        ).by(0)
      end
    end

    context 'fbo' do
      let(:account) { create(:account, bank_client: Vault::Client::TP_FBO_KEY) }
      it 'issues the cards' do
        user
          .account_ownerships
          .find_by(account: account)
          .update(tp_owner_id: '1234')
        expect(account.cards_issued_at).to eq nil
        expect(user.cards).to_not be_present
        issuer = Cards::IssuanceRecorder.new(user: user, account: account)
        expect(issuer).to receive(:issue_first_card).and_call_original
        expect(Cards::IssuanceRecorder).to receive(:new).with(
          user: user,
          account: account,
          skip_notifications: true,
          card_product: virtual_card_product
        ).and_return issuer
        expect { account.issue_virtual_cards }.to change(
          CardIssueRecord,
          :count
        ).by(1)

        cir = user.reload.card_issue_records.last
        expect(cir.account).to eq account
        expect(account.virtual_cards_issued_at).to_not eq nil
      end
    end
  end
end
