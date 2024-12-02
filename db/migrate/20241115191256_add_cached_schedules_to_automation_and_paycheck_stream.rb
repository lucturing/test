class AddCachedSchedulesToAutomationAndPaycheckStream < ActiveRecord::Migration[7.0]
  def change
    add_column :automations, :cached_schedule, :jsonb, default: []
    add_column :paycheck_streams, :cached_schedule, :jsonb, default: []
    add_index :automations, :cached_schedule, using: :gin
    add_index :paycheck_streams, :cached_schedule, using: :gin
  end
end
