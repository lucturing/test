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

class Account < ApplicationRecord
  encrypt_with_public_key :account_number,
                          key_pair: URI.decode(ENV.fetch('SEC_KEY_2'))

  belongs_to :user
  belongs_to :account_application
  belongs_to :product
  belongs_to :primary_account, class_name: 'Account', optional: true

  has_many :cards, dependent: :destroy
  has_many :decryption_logs, as: :source
  has_many :balance_snapshots, dependent: :destroy
  has_many :trans

  def routing_number
    '031101169'
  end

  def raw_balance_data
    return OpenStruct.new(balance: 0, balance_without_pending: 0)
    # @raw_balance_data ||= Galileo::Balance.new(account: self).fetch_balance
  end

  def decrypted_account_number(decrypter:, reason: nil)
    log =
      DecryptionLog.new(
        decrypter: decrypter,
        source: self,
        field: 'account_number',
        notes: reason
      )
    if decryption_authorized(decrypter)
      log.result = 'authorized'
      log.save
      account_number.decrypt(ENV.fetch('SEC_PASS_2'))
    else
      log.result = 'unauthorized'
      log.save
      raise UnauthorizedDecryptionAttempt.new(
              "#{decrypter.class} ##{
                decrypter.id
              } cannot decrypt 'account_number' on Profile ##{id}"
            )
    end
  end

  def decryption_authorized(decrypter)
    if decrypter.respond_to?(:can_decrypt?) && decrypter.can_decrypt?
      return true
    end
    decrypter.id == user_id
  end

  def mark_first_transaction(transaction:)
    update(first_card_transaction_at: transaction.occurred_at)
    ActivityEvent.create(
      event: 'first_account_transaction',
      user: user,
      meta: { id: id, transaction_id: transaction.id }
    )
  end
end
