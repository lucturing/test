class AddSourceToAutomations < ActiveRecord::Migration[7.0]
  def change
    add_column :automations, :source_type, :string
    add_column :automations, :source_id, :bigint

    add_index :automations, [:source_type, :source_id]
  end
end
