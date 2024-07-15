class RemoveSsnFromCompanion < ActiveRecord::Migration[7.0]
  def change
    remove_column :companions, :ssn_token
    remove_column :companions, :ssn_last_4
  end
end
