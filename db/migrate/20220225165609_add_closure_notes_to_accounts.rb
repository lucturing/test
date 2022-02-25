class AddClosureNotesToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :closure_notes, :text
  end
end
