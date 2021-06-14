class BackfillAccountIdOnBillInfos < ActiveRecord::Migration[6.1]
  def change
    BillInfo.all.map do |bi|
      next unless bi.relationship
      a = bi.relationship.users.first&.main_account
      # bi.destroy unless a
      bi.update(account: a)
    end
  end
end
