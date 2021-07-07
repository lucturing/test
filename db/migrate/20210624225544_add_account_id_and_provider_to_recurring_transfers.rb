class AddAccountIdAndProviderToRecurringTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :recurring_transfers, :account_id, :integer
    add_column :recurring_transfers, :provider, :string

    RecurringTransfer.all.map do |rt|
      rt.update(account_id: rt.involved_account.id) if rt.involved_account
    end

    RecurringTransfer
      .where(from_type: 'Counterparty')
      .or(RecurringTransfer.where(to_type: 'Counterparty'))
      .update_all(provider: 'ach')
    RecurringTransfer
      .where(from_type: 'Goal')
      .or(RecurringTransfer.where(to_type: 'Goal'))
      .update_all(provider: 'zeta_book')

    add_index :recurring_transfers, :account_id
    add_index :recurring_transfers, :provider
  end
end
