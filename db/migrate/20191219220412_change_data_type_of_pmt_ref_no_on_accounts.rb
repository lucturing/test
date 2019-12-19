class ChangeDataTypeOfPmtRefNoOnAccounts < ActiveRecord::Migration[6.0]
  def change
    change_column :accounts, :pmt_ref_no, :string, null: false
  end
end
