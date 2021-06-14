class BackfillAccountIdOnCheckDeposits < ActiveRecord::Migration[6.1]
  def change
    CheckDeposit.all.map { |ck| ck.update(account_id: ck.deposit_account.id) }
  end
end
