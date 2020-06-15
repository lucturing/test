# == Schema Information
#
# Table name: accounts
#
#  id                        :bigint           not null, primary key
#  account_number            :binary
#  account_number_iv         :binary
#  account_number_key        :binary
#  balance                   :bigint           default(0)
#  balance_without_pending   :bigint           default(0)
#  cip                       :string
#  first_card_transaction_at :datetime
#  galileo_account_number    :integer          not null
#  initially_funded_at       :datetime
#  last_four                 :integer
#  last_updated_at           :datetime
#  pending_adjustments       :bigint           default(0)
#  pending_billpay           :bigint           default(0)
#  pending_purchase          :bigint           default(0)
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  account_application_id    :integer          not null
#  primary_account_id        :integer
#  product_id                :integer          not null
#  user_id                   :integer          not null
#
# Indexes
#
#  index_accounts_on_account_application_id     (account_application_id)
#  index_accounts_on_first_card_transaction_at  (first_card_transaction_at)
#  index_accounts_on_galileo_account_number     (galileo_account_number)
#  index_accounts_on_last_updated_at            (last_updated_at)
#  index_accounts_on_primary_account_id         (primary_account_id)
#  index_accounts_on_user_id                    (user_id)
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
