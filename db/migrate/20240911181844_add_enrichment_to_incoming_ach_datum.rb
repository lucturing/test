class AddEnrichmentToIncomingAchDatum < ActiveRecord::Migration[7.0]
  def change
    add_column :incoming_ach_data, :paycheck_detected, :boolean,
               default: false, null: false
    add_column :incoming_ach_data, :enriched_at, :datetime
    add_column :incoming_ach_data, :vendor_id, :integer
    add_column :incoming_ach_data, :vendor_matcher_id, :integer
    add_column :incoming_ach_data, :vendor_name, :string
  end
end
