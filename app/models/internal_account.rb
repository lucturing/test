# == Schema Information
#
# Table name: internal_accounts
#
#  id                              :bigint           not null, primary key
#  active                          :boolean          default(TRUE), not null
#  balances_updated_at             :datetime
#  bank_client                     :string           not null
#  key                             :string           not null
#  last_available_balance_in_cents :integer
#  last_current_balance_in_cents   :integer
#  mask                            :string
#  purpose                         :string
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  external_id                     :string
#
# Indexes
#
#  index_internal_accounts_on_active       (active)
#  index_internal_accounts_on_bank_client  (bank_client)
#  index_internal_accounts_on_external_id  (external_id) UNIQUE
#  index_internal_accounts_on_key          (key)
#
class InternalAccount < ApplicationRecord
  def self.fees_account
    find_by(key: 'funding-book-mirror')
  end

  after_create :sync_ht
  alias_attribute :tp_id, :external_id

  def vault_client
    @vault_client ||= Vault::Client.new(context: bank_client)
  end

  def update_from_source
    InternalAccounts::Updater.new(internal_account: self).process
  end

  def sync_ht
    if HiddenTemple::Client.online?
      HiddenTemple::Account.new(account: self).upsert
    end
  end

  def demo?
    false
  end
end
