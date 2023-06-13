class CreateAutomationDisbursements < ActiveRecord::Migration[7.0]
  def change
    create_table :automation_disbursements do |t|
      t.string :source_type
      t.integer :source_id
      t.string :target_type
      t.integer :target_id
      t.integer :amount_in_cents

      t.timestamps
    end
  end
end
