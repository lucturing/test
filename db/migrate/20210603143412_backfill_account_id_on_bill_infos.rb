class BackfillAccountIdOnBillInfos < ActiveRecord::Migration[6.1]
  def change
    BillInfo.all.map do |bi|
      next unless bi.relationship
      a = bi.relationship.users.first&.main_account
      a ? bi.update(account: a) : bi.destroy
    end
  end
end
