class BackfillOwnerTypeOnTran < ActiveRecord::Migration[7.0]
  def change
    Tran.where.not(owner_id: nil).update_all(owner_type: 'User')
  end
end
