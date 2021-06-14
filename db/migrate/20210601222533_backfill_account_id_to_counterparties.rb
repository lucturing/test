class BackfillAccountIdToCounterparties < ActiveRecord::Migration[6.1]
  def change
    Counterparty.all.map do |cp|
      if cp.creator && cp.creator.main_account
        cp.update(account_id: cp.creator.main_account.id)
      end
    end
  end
end
