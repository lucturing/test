class BackfillAccountIdOnTransfers < ActiveRecord::Migration[6.1]
  def change
    Transfer.all.map do |t|
      t.update(account_id: t.involved_account.id) if t.involved_account
    end
  end
end
