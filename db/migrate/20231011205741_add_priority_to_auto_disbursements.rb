class AddPriorityToAutoDisbursements < ActiveRecord::Migration[7.0]
  def change
    add_column :automation_disbursements, :priority, :integer, default: 0
    add_index :automation_disbursements, :priority
  end
end
