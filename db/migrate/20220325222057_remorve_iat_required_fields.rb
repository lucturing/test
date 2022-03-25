class RemorveIatRequiredFields < ActiveRecord::Migration[6.1]
  def change
    change_column :internal_account_trans, :external_type, :string, null: true
  end
end
