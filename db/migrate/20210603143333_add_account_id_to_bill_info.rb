class AddAccountIdToBillInfo < ActiveRecord::Migration[6.1]
  def change
    add_column :bill_infos, :account_id, :integer
  end
end
