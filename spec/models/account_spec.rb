# == Schema Information
#
# Table name: accounts
#
#  id                                 :bigint           not null, primary key
#  access_token                       :string
#  access_token_at_close              :string
#  account_limit                      :bigint
#  available_balance                  :bigint
#  balance_updated_at                 :datetime
#  category                           :string           default("processing")
#  closed_at                          :datetime
#  credit_api_enabled                 :boolean          default(FALSE)
#  current_balance                    :bigint
#  do_not_sync                        :boolean          default(FALSE)
#  first_processing_completed_at      :datetime
#  historical_processing_completed_at :datetime
#  linked                             :boolean          default(FALSE), not null
#  mask                               :string
#  nickname                           :string
#  no_transactions_before             :datetime
#  offline                            :boolean          default(FALSE)
#  offlined_at                        :datetime
#  ownership                          :string           default("personal")
#  partner_balance_viewable           :boolean          default(FALSE), not null
#  partner_transaction_viewable       :boolean          default(FALSE), not null
#  plaid_available_products           :text             default([]), is an Array
#  plaid_name                         :string
#  plaid_official_name                :string
#  plaid_primary_type                 :string
#  plaid_sub_type                     :string
#  public_token                       :string
#  shadow                             :boolean          default(FALSE)
#  system                             :boolean          default(FALSE), not null
#  transactions_updated_at            :datetime
#  unlinked_at                        :datetime
#  visibility                         :string           default("private")
#  created_at                         :datetime         not null
#  updated_at                         :datetime         not null
#  institution_id                     :integer
#  plaid_webhook_id                   :string
#  promoted_to_account_id             :integer
#  user_id                            :integer          not null
#
# Indexes
#
#  index_accounts_on_access_token_at_close               (access_token_at_close)
#  index_accounts_on_category                            (category)
#  index_accounts_on_closed_at                           (closed_at)
#  index_accounts_on_credit_api_enabled                  (credit_api_enabled)
#  index_accounts_on_do_not_sync                         (do_not_sync)
#  index_accounts_on_first_processing_completed_at       (first_processing_completed_at)
#  index_accounts_on_historical_processing_completed_at  (historical_processing_completed_at)
#  index_accounts_on_institution_id                      (institution_id)
#  index_accounts_on_nickname                            (nickname)
#  index_accounts_on_offline                             (offline)
#  index_accounts_on_offlined_at                         (offlined_at)
#  index_accounts_on_ownership                           (ownership)
#  index_accounts_on_plaid_available_products            (plaid_available_products)
#  index_accounts_on_plaid_name                          (plaid_name)
#  index_accounts_on_plaid_webhook_id                    (plaid_webhook_id)
#  index_accounts_on_shadow                              (shadow)
#  index_accounts_on_system                              (system)
#  index_accounts_on_unlinked_at                         (unlinked_at)
#  index_accounts_on_user_id                             (user_id)
#  index_accounts_on_visibility                          (visibility)
#

require 'rails_helper'

RSpec.describe Account, type: :model do
  let(:account) { create(:account) }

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

    it 'creates an activity event in the stream' do
      account # generate it first
      expect { account.mark_first_transaction(transaction: tx) }.to change(
        ActivityEvent,
        :count
      ).by(2)
      evt = ActivityEvent.where(user_id: account.users.first.id).last
      expect(evt.event).to eq 'first_account_transaction'
      expect(evt.meta).to eq({ 'id' => account.id, 'transaction_id' => tx.id })
    end
  end

  describe '#issue_cards' do
    let(:user) { account.users.first }
    let(:partner) { account.users.last }

    it 'issues a card for each user that has a tp_person_id' do
      user.update(tp_person_id: '1234')
      expect(user.cards).to_not be_present
      partner.destroy
      expect(Cards::IssueCardJob).to receive(:perform_later).with(
        user_id: user.id, account_id: account.id
      )
      account.issue_cards
    end

    it 'gets a tp id and then issues cards if the user doesnt have a tp id' do
      expect(user.tp_person_id).to eq nil
      partner.destroy
      expect_any_instance_of(Treasury::Person).to receive(
        :update_local_person_ids_from_account
      ).with(account: account)
      expect(Cards::IssueCardJob).to receive(:perform_later).with(
        user_id: user.id, account_id: account.id
      )
      account.issue_cards
    end

    it 'raises a sentry error if the user already has cards for the account' do
      partner.destroy
      user.cards << create(:card, account: account)
      user.save
      expect(Raven).to receive(:capture_message).with(
        "User #{user.id} already has a card for Account #{account.id}"
      )
      account.issue_cards
    end

    it 'updates the issued timestamp' do
      expect(account.cards_issued_at).to eq nil
      partner.destroy
      expect_any_instance_of(Treasury::Person).to receive(
        :update_local_person_ids_from_account
      ).with(account: account)
      account.issue_cards
      expect(account.reload.cards_issued_at).to_not eq nil
    end
  end
end
