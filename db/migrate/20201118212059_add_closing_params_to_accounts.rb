class AddClosingParamsToAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :accounts, :requested_close_at, :datetime
    add_column :accounts, :close_requester_id, :integer
    add_column :accounts, :close_requester_type, :string
    add_column :accounts, :closed_at, :datetime
    add_column :accounts, :closer_id, :integer
    add_column :accounts, :closer_type, :string
    add_column :accounts, :closure_reason, :string

    add_index :accounts, :requested_close_at
    add_index :accounts, :closed_at
  end
end
