class BackfillAccountIdOnCheckDeposits < ActiveRecord::Migration[6.1]
  def change
    CheckDeposit.all.map do |ck|
      ck.update(account_id: ck.deposit_account.id) if ck.deposit_account
    end
  end
end
