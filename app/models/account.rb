# == Schema Information
#
# Table name: accounts
#
#  id                      :bigint           not null, primary key
#  account_number          :binary
#  account_number_iv       :binary
#  account_number_key      :binary
#  balance                 :bigint           default(0)
#  balance_without_pending :bigint           default(0)
#  cip                     :string
#  galileo_account_number  :integer          not null
#  initially_funded_at     :datetime
#  last_four               :integer
#  pending_adjustments     :bigint           default(0)
#  pending_billpay         :bigint           default(0)
#  pending_purchase        :bigint           default(0)
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_application_id  :integer          not null
#  primary_account_id      :integer
#  product_id              :integer          not null
#  user_id                 :integer          not null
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
  encrypt_with_public_key :account_number, key_pair: URI.decode(ENV.fetch('SEC_KEY_2'))

  belongs_to :user
  belongs_to :account_application
  belongs_to :product
  belongs_to :primary_account, class_name: 'Account', optional: true

  has_many :cards, dependent: :destroy
  has_many :decryption_logs, as: :source
  has_many :balance_snapshots, dependent: :destroy

  def decrypted_account_number(decrypter:, reason: nil)
    log = DecryptionLog.new(decrypter: decrypter, source: self, field: 'account_number', notes: reason)
    if decryption_authorized(decrypter)
      log.result = 'authorized'
      log.save
      account_number.decrypt(ENV.fetch('SEC_PASS_2'))
    else
      log.result = 'unauthorized'
      log.save
      raise UnauthorizedDecryptionAttempt.new("#{decrypter.class} ##{decrypter.id} cannot decrypt 'account_number' on Profile ##{id}")
    end
  end

  def decryption_authorized(decrypter)
    return true if decrypter.respond_to?(:can_decrypt?) && decrypter.can_decrypt?
    decrypter.id == user_id
  end
end
