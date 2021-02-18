class AddPreviousTpPersonApplicationIdsToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users,
               :previously_recorded_tp_ids,
               :jsonb,
               null: false, default: {}
  end
end
